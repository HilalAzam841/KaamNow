import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/core/locale_controller.dart';
import 'package:kaamnow/l10n/l10n.dart';
import 'package:kaamnow/models/admin_models.dart';
import 'package:kaamnow/models/models.dart';
import 'package:kaamnow/ui/admin/admin_shell.dart';
import 'package:kaamnow/ui/customer/new_request_screen.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'admin_test.dart' show adminHarness, paged, pumpAdmin;
import 'helpers.dart';

Map<String, dynamic> cityJson({int id = 1, String name = 'Lahore', String lat = '31.520400', String lng = '74.358700',
        String radius = '50.0', List<int>? categories, String? fee}) =>
    {
      'id': id,
      'name': name,
      'slug': name.toLowerCase(),
      'latitude': lat,
      'longitude': lng,
      'radius_km': radius,
      'category_ids': categories,
      'emergency_fee': fee,
    };

final karachi = cityJson(id: 2, name: 'Karachi', lat: '24.860700', lng: '67.001100', radius: '45.0',
    categories: [2], fee: '700.00');

Map<String, dynamic> configWithCities() => {...configJson(), 'cities': [cityJson(), karachi]};

Future<Harness> pumpNewJob(WidgetTester tester, NewRequestScreen screen, {Map<String, dynamic>? config}) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = Harness(access: 'A', refresh: 'R');
  h.backend.on('GET /app/config/', (_) => ok(config ?? configWithCities()));
  h.backend.on('GET /auth/me/', (_) => ok(userJson()));
  h.backend.on('GET /addresses/', (_) => ok([]));
  h.backend.on('GET /requests/slots/', (_) => ok([]));
  h.backend.on('GET /services/categories/', (_) => ok(paged([
        {'id': 1, 'name': 'Electrician', 'slug': 'electrician', 'is_active': true},
        {'id': 2, 'name': 'Plumber', 'slug': 'plumber', 'is_active': true},
      ])));
  await h.session.restore();
  final router = GoRouter(routes: [GoRoute(path: '/', builder: (_, _) => Scaffold(body: screen))]);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: h.session),
      ChangeNotifierProvider(create: (_) => LocaleController()),
    ],
    child: MaterialApp.router(localizationsDelegates: AppLocalizations.localizationsDelegates, routerConfig: router),
  ));
  await tester.pumpAndSettle();
  return h;
}

void main() {
  setUpAll(() => initializeDateFormatting());

  test('cities parse from the app config and a point finds its city', () {
    final config = ClientConfig.fromJson(configWithCities());
    expect(config.cities.map((c) => c.name), ['Lahore', 'Karachi']);
    final k = config.cities[1];
    expect(k.categoryIds, [2]);
    expect(k.emergencyFee, '700.00');
    expect(k.offers(1), isFalse);
    expect(config.cities[0].offers(1), isTrue, reason: 'no list means every service');
    expect(cityAt(config.cities, 31.51, 74.34)?.name, 'Lahore');
    expect(cityAt(config.cities, 24.9, 67.05)?.name, 'Karachi');
    expect(cityAt(config.cities, 30.1575, 71.5249), isNull, reason: 'Multan is not set up');
    expect(ClientConfig.fromJson(configJson()).cities, isEmpty, reason: 'older servers send no cities');
  });

  test('admin cities parse', () {
    final c = AdminCity.fromJson({
      'id': 2, 'name': 'Karachi', 'name_ur': 'کراچی', 'latitude': '24.860700', 'longitude': '67.001100',
      'radius_km': '45.0', 'is_active': false, 'categories': [2, 3], 'emergency_fee': null, 'sort_order': 1,
      'open_requests': 3, 'total_requests': 10,
    });
    expect(c.isActive, isFalse);
    expect(c.categories, [2, 3]);
    expect(c.emergencyFee, isNull);
    expect(c.openRequests, 3);
  });

  testWidgets('a pin outside every city is refused before posting', (tester) async {
    final h = await pumpNewJob(tester, const NewRequestScreen(categoryId: 1, initialPin: LatLng(30.1575, 71.5249)));
    expect(find.byKey(const Key('outside-cities')), findsOneWidget);
    expect(find.textContaining('We work in: Lahore, Karachi'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('req-title')), 'Fan not working');
    await tester.enterText(find.byKey(const Key('req-description')), 'The bedroom fan stopped after a surge.');
    await tester.enterText(find.byKey(const Key('req-address')), 'House 1, Street 2');
    await tester.tap(find.byKey(const Key('req-submit')));
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('POST /requests/'), isEmpty);
  });

  testWidgets('inside a city the job shows its city, services and emergency fee', (tester) async {
    await pumpNewJob(tester, const NewRequestScreen(categoryId: 1, initialPin: LatLng(24.9, 67.05)));
    expect(find.byKey(const Key('outside-cities')), findsNothing);
    expect(find.text('This job is in Karachi.'), findsOneWidget);
    expect(find.byKey(const Key('service-not-in-city')), findsOneWidget, reason: 'Karachi only offers plumbing');
    expect(find.textContaining('Rs 700'), findsOneWidget, reason: "Karachi's own emergency fee");
  });

  testWidgets('emergency jobs are offered with no extra fee', (tester) async {
    await pumpNewJob(tester, const NewRequestScreen(categoryId: 1),
        config: {...configJson(), 'emergency': {'enabled': true, 'fee': '0.00'}});
    expect(find.text('Shown first to workers. No extra fee.'), findsOneWidget);
  });

  testWidgets('before a pin, city chips move the map', (tester) async {
    await pumpNewJob(tester, const NewRequestScreen(categoryId: 1));
    expect(find.byKey(const Key('city-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('city-2')));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(find.byKey(const Key('city-2'))).selected, isTrue);
  });

  testWidgets('an admin adds a city with its services', (tester) async {
    final h = await adminHarness();
    final cities = <Map<String, dynamic>>[
      {'id': 1, 'name': 'Lahore', 'name_ur': 'لاہور', 'latitude': '31.520400', 'longitude': '74.358700',
       'radius_km': '50.0', 'is_active': true, 'categories': [], 'emergency_fee': null, 'sort_order': 0,
       'open_requests': 2, 'total_requests': 9},
    ];
    h.backend.on('GET /admin/cities/', (_) => ok(cities));
    h.backend.on('GET /services/categories/', (_) => ok(paged([
          {'id': 1, 'name': 'Electrician', 'slug': 'electrician', 'is_active': true},
          {'id': 2, 'name': 'Plumber', 'slug': 'plumber', 'is_active': true},
        ])));
    h.backend.on('POST /admin/cities/', (req) {
      final b = jsonDecode(req.body) as Map<String, dynamic>;
      final made = {...b, 'id': 2, 'open_requests': 0, 'total_requests': 0};
      cities.add(made);
      return ok(made, status: 201);
    });
    await pumpAdmin(tester, h);
    expect(adminDestinations.any((d) => d.path == '/admin/cities'), isTrue);
    GoRouter.of(tester.element(find.byType(AdminShell))).go('/admin/cities');
    await tester.pumpAndSettle();
    expect(find.textContaining('Lahore · لاہور'), findsOneWidget);
    expect(find.textContaining('every service'), findsOneWidget);

    await tester.tap(find.byKey(const Key('new-city')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('city-name')), 'Karachi');
    await tester.enterText(find.byKey(const Key('city-lat')), '24.8607');
    await tester.enterText(find.byKey(const Key('city-lng')), '67.0011');
    await tester.tap(find.byKey(const Key('city-cat-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('city-save')));
    await tester.pumpAndSettle();
    final body = jsonDecode(h.backend.callsTo('POST /admin/cities/').single.body) as Map<String, dynamic>;
    expect(body['name'], 'Karachi');
    expect(body['radius_km'], '40');
    expect(body['categories'], [2]);
    expect(body['is_active'], isTrue);
    expect(find.textContaining('Karachi'), findsOneWidget);
    expect(find.textContaining('Plumber'), findsOneWidget);
  });
}
