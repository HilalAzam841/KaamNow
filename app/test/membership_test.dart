import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/core/install/install_controller.dart';
import 'package:kaamnow/core/push/push_controller.dart';
import 'package:kaamnow/models/admin_models.dart';
import 'package:kaamnow/models/models.dart';
import 'package:kaamnow/ui/account/membership_screen.dart';
import 'package:kaamnow/ui/admin/admin_shell.dart';
import 'package:kaamnow/ui/bookings/promo_box.dart';
import 'package:kaamnow/ui/worker/job_feed_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'admin_test.dart' show adminHarness, paged, pumpAdmin;
import 'favourites_test.dart' show tall;
import 'helpers.dart';
import 'portfolio_test.dart' show workerProfileJson;
import 'promos_test.dart' show pumpScreen;

Map<String, dynamic> planJson({int id = 1, String name = 'KaamNow Plus'}) => {
  'id': id,
  'name': name,
  'description': 'Save on every job.',
  'price': '499.00',
  'duration_days': 30,
  'discount_percent': '10.00',
  'max_discount_per_job': '300.00',
  'covers_emergency_fee': true,
  'priority': true,
};

Map<String, dynamic> withJazzCash() => {
  ...configJson(),
  'payment_methods': [
    {'code': 'cash', 'label': 'Cash', 'available': true},
    {'code': 'jazzcash', 'label': 'JazzCash', 'available': true},
  ],
};

void main() {
  setUpAll(() => initializeDateFormatting());

  test('membership models parse', () {
    final p = MembershipPlan.fromJson(planJson());
    expect(p.percentLabel, '10');
    expect(p.coversEmergencyFee && p.priority && p.hasDiscount, isTrue);
    final mine = MyMembership.fromJson({
      'active': {
        'id': 3,
        'plan': planJson(),
        'status': 'active',
        'amount': '499.00',
        'ends_at': '2026-12-30T10:00:00Z',
      },
      'saved': '450.00',
      'history': [],
    });
    expect(mine.active!.plan.name, 'KaamNow Plus');
    expect(MyMembership.fromJson({'active': null, 'saved': '0.00', 'history': []}).active, isNull);
    final q = PaymentQuote.fromJson({
      'total': '2000.00',
      'amount': '1800.00',
      'discount': '200.00',
      'member_plan': 'KaamNow Plus',
      'member_discount': '200.00',
    });
    expect(q.hasMember, isTrue);
    expect(ServiceRequest.fromJson({...requestJson(), 'is_priority': true}).isPriority, isTrue);
    expect(AdminMembershipPlan.fromJson({...planJson(), 'members': 4, 'is_active': true}).members, 4);
  });

  testWidgets('a customer sees the perks and buys a plan', (tester) async {
    tall(tester);
    final h = await pumpScreen(
      tester,
      const MembershipScreen(),
      config: withJazzCash(),
      setup: (h) {
        h.backend.on('GET /membership/', (_) => ok({'active': null, 'saved': '0.00', 'history': []}));
        h.backend.on('GET /membership/plans/', (_) => ok([planJson()]));
        h.backend.on(
          'POST /membership/',
          (_) => ok({
            'membership': {'id': 3, 'plan': planJson(), 'status': 'pending_payment', 'amount': '499.00'},
            'checkout': null,
          }, status: 201),
        );
      },
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Become a member'), findsOneWidget);
    expect(find.text('10% off every job (up to Rs 300 a job)'), findsOneWidget);
    expect(find.text('No emergency fee on urgent jobs'), findsOneWidget);
    expect(find.text('Your jobs are shown first to workers'), findsOneWidget);
    expect(find.text('Rs 499 / 30 days'), findsOneWidget);
    expect(find.byKey(const Key('buy-1-cash')), findsNothing, reason: 'online only');
    await tester.tap(find.byKey(const Key('buy-1-jazzcash')));
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /membership/').single.body), {'plan': 1, 'method': 'jazzcash'});
  });

  testWidgets('a member sees until when, what they saved, and can renew but not switch', (tester) async {
    tall(tester);
    await pumpScreen(
      tester,
      const MembershipScreen(),
      config: withJazzCash(),
      setup: (h) {
        h.backend.on(
          'GET /membership/',
          (_) => ok({
            'active': {
              'id': 3,
              'plan': planJson(),
              'status': 'active',
              'amount': '499.00',
              'ends_at': '2026-12-30T10:00:00Z',
            },
            'saved': '450.00',
            'history': [],
          }),
        );
        h.backend.on('GET /membership/plans/', (_) => ok([planJson(), planJson(id: 2, name: 'Gold')]));
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('You are a KaamNow Plus member'), findsOneWidget);
    expect(find.text('Saved so far: Rs 450'), findsOneWidget);
    expect(find.text('Renew with JazzCash'), findsOneWidget);
    expect(find.byKey(const Key('buy-2-jazzcash')), findsNothing);
    expect(find.textContaining('You can change to this plan after'), findsOneWidget);
  });

  testWidgets('the pay box shows the member discount', (tester) async {
    await pumpScreen(
      tester,
      PromoBox(bookingId: 21, onChanged: (_) {}),
      setup: (h) {
        h.backend.on(
          'POST /promos/check/',
          (_) => ok({
            'total': '2000.00',
            'promo_code': '',
            'promo_description': '',
            'promo_discount': '0.00',
            'member_plan': 'KaamNow Plus',
            'member_discount': '200.00',
            'credit_balance': '0.00',
            'credit_used': '0.00',
            'discount': '200.00',
            'amount': '1800.00',
            'max_discount': '1000.00',
          }),
        );
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('KaamNow Plus member discount: Rs 200 off'), findsOneWidget);
    expect(find.text('You pay Rs 1,800'), findsOneWidget);
  });

  testWidgets('workers see which jobs are from members', (tester) async {
    await pumpScreen(
      tester,
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PushController(bannerDismissed: true)),
          ChangeNotifierProvider(create: (_) => InstallController(bannerDismissed: true)),
        ],
        child: const JobFeedScreen(refreshEvery: Duration(seconds: 20)),
      ),
      role: 'worker',
      setup: (h) {
        h.backend.on('GET /workers/me/', (_) => ok({...workerProfileJson(), 'verification_status': 'verified'}));
        h.backend.on(
          'GET /requests/',
          (_) => ok(
            paged([
              {...requestJson(), 'is_priority': true},
            ]),
          ),
        );
      },
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('member-job-11')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an admin adds a plan and activates a membership paid at the office', (tester) async {
    final h = await adminHarness();
    final plans = <Map<String, dynamic>>[];
    h.backend.on('GET /admin/membership-plans/', (_) => ok(plans));
    h.backend.on('POST /admin/membership-plans/', (req) {
      final made = {...(jsonDecode(req.body) as Map<String, dynamic>), 'id': 5, 'members': 0, 'sort_order': 0};
      plans.add(made);
      return ok(made, status: 201);
    });
    var status = 'pending_payment';
    Map<String, dynamic> m() => {
      'id': 9,
      'customer_name': 'Ayesha Khan',
      'customer_phone': '+923001234567',
      'plan_name': 'Basic',
      'status': status,
      'amount': '299.00',
      'payment_reference': 'KN1',
    };
    h.backend.on('GET /admin/memberships/', (_) => ok(paged([m()])));
    h.backend.on('POST /admin/memberships/9/activate/', (_) {
      status = 'active';
      return ok(m());
    });
    await pumpAdmin(tester, h);
    expect(adminDestinations.any((d) => d.path == '/admin/membership'), isTrue);
    GoRouter.of(tester.element(find.byType(AdminShell))).go('/admin/membership');
    await tester.pumpAndSettle();
    expect(find.text('No plans yet.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('new-mplan')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('mp-name')), 'Basic');
    await tester.enterText(find.byKey(const Key('mp-percent')), '60');
    await tester.tap(find.byKey(const Key('mp-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mp-error')), findsOneWidget, reason: 'no price yet');
    await tester.enterText(find.byKey(const Key('mp-price')), '299');
    await tester.tap(find.byKey(const Key('mp-save')));
    await tester.pumpAndSettle();
    expect(find.text('Discount must be 0 to 50%.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('mp-percent')), '5');
    await tester.tap(find.byKey(const Key('mp-save')));
    await tester.pumpAndSettle();
    final body = jsonDecode(h.backend.callsTo('POST /admin/membership-plans/').single.body) as Map<String, dynamic>;
    expect(body['price'], '299.00');
    expect(body['discount_percent'], '5.00');
    expect(body['max_discount_per_job'], isNull);
    expect(body.containsKey('covers_emergency_fee'), isFalse, reason: 'emergency jobs have no fee');
    expect(find.textContaining('Basic · Rs 299 / 30 days'), findsOneWidget);

    await tester.tap(find.text('Waiting for payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('activate-membership-9')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activate').last);
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('POST /admin/memberships/9/activate/'), hasLength(1));
  });
}
