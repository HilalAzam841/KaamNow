import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/core/live_events.dart';
import 'package:kaamnow/ui/shell/home_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'helpers.dart';
import 'layout_test.dart' show screen, signedIn;

/// A socket the test drives: frames pushed into [server] reach the app.
class FakeChannel implements WebSocketChannel {
  FakeChannel(this.url);
  final Uri url;
  final server = StreamController<dynamic>();
  final sent = <dynamic>[];

  @override
  Stream get stream => server.stream;
  @override
  Future<void> get ready => Future.value();
  @override
  int? get closeCode => null;
  @override
  WebSocketSink get sink => _Sink(this);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Sink implements WebSocketSink {
  _Sink(this.c);
  final FakeChannel c;
  @override
  void add(dynamic data) => c.sent.add(data);
  @override
  Future close([int? code, String? reason]) async => c.server.close();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  setUpAll(() => initializeDateFormatting());

  late List<FakeChannel> channels;
  setUp(() {
    channels = [];
    liveSocketConnector = (url) {
      final c = FakeChannel(url);
      channels.add(c);
      return c;
    };
  });
  tearDown(() => liveSocketConnector = null);

  testWidgets('worker is alerted at once when a customer accepts their offer, and My Offers reloads',
      (tester) async {
    screen(tester, const Size(400, 860));
    final h = await signedIn(tester, role: 'worker', name: 'Bilal Ahmed');
    h.backend.on('GET /offers/', (_) => ok({'count': 1, 'next': null, 'previous': null, 'results': [offerJson()]}));
    GoRouter.of(tester.element(find.byType(HomeShell))).go('/offers');
    await tester.pumpAndSettle();

    expect(channels, hasLength(1), reason: 'one live channel for the signed-in user');
    expect(channels.single.url.path, '/ws/me/');
    expect(channels.single.url.queryParameters['token'], 'A');
    final before = h.backend.callsTo('GET /offers/').length;
    expect(before, greaterThan(0));

    channels.single.server.add(jsonEncode({
      'type': 'notification',
      'data': {
        'id': 91,
        'type': 'offer_accepted',
        'title': 'Your offer was accepted',
        'body': 'Ayesha accepted your offer of Rs 1500.',
        'data': {'booking_id': 21, 'offer_id': 3},
        'created_at': '2026-12-18T07:00:00Z',
      },
    }));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('live-alert')), findsOneWidget);
    expect(find.text('Your offer was accepted'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'bell goes from 2 to 3 without waiting for the poll');
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('GET /offers/').length, greaterThan(before), reason: 'the list reloads itself');

    // Open goes straight to the new booking.
    h.backend.on('GET /bookings/21/', (_) => ok(bookingJson()));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('GET /bookings/21/'), isNotEmpty);
  });

  testWidgets('the pop-up goes away by itself, and opening Alerts clears the number on the bell', (tester) async {
    screen(tester, const Size(400, 860));
    final h = await signedIn(tester);
    var read = false;
    h.backend.on('GET /notifications/unread-count/', (_) => ok({'unread': read ? 0 : 3}));
    h.backend.on('GET /notifications/', (_) => ok({
          'count': 1, 'next': null, 'previous': null,
          'results': [
            {'id': 91, 'type': 'new_offer', 'title': 'New offer received', 'body': 'Bilal offered Rs 1,500.',
              'data': {'request_id': 11}, 'is_read': read, 'created_at': '2026-12-18T07:00:00Z'},
          ],
        }));
    h.backend.on('POST /notifications/read-all/', (_) {
      read = true;
      return ok({'marked_read': 3});
    });
    channels.single.server.add(jsonEncode({
      'type': 'notification',
      'data': {'id': 91, 'type': 'new_offer', 'title': 'New offer received', 'body': 'Bilal offered Rs 1,500.',
          'data': {'request_id': 11}},
    }));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-alert')), findsOneWidget);
    expect(find.byType(Badge), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-alert')), findsNothing, reason: 'even though it has an Open button');

    await tester.tap(find.byKey(const Key('shell-alerts')));
    await tester.pumpAndSettle();
    expect(find.text('New offer received'), findsOneWidget);
    expect(h.backend.callsTo('POST /notifications/read-all/'), isNotEmpty);
    expect(find.byType(Badge), findsNothing);
  });

  testWidgets('a notification without a page still alerts, with no Open button', (tester) async {
    screen(tester, const Size(400, 860));
    await signedIn(tester);
    channels.single.server.add(jsonEncode({
      'type': 'notification',
      'data': {'id': 5, 'type': 'system', 'title': 'Welcome', 'body': '', 'data': {}},
    }));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('Open'), findsNothing);
    // Unknown frames are ignored.
    channels.single.server.add('not json');
    channels.single.server.add(jsonEncode({'type': 'pong'}));
    await tester.pumpAndSettle();
  });

  testWidgets('customer: a new offer shows on the job page at once, with the alert', (tester) async {
    screen(tester, const Size(400, 860));
    final h = await signedIn(tester);
    var offers = <Object>[];
    h.backend.on('GET /requests/11/', (_) => ok(requestJson()));
    h.backend.on('GET /requests/11/offers/', (_) => ok({'count': offers.length, 'next': null, 'previous': null, 'results': offers}));
    GoRouter.of(tester.element(find.byType(HomeShell))).go('/requests/11');
    await tester.pumpAndSettle();
    final before = h.backend.callsTo('GET /requests/11/offers/').length;

    // The worker sends an offer: the server pushes a silent refresh and the alert.
    offers = [offerJson()];
    channels.single.server.add(jsonEncode({'type': 'refresh', 'data': {'what': 'offers', 'request_id': 11, 'offer_id': 3}}));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(h.backend.callsTo('GET /requests/11/offers/').length, greaterThan(before), reason: 'reloads without waiting');
    expect(find.byKey(const Key('live-alert')), findsNothing, reason: 'a refresh alone shows no alert');

    channels.single.server.add(jsonEncode({
      'type': 'notification',
      'data': {'id': 92, 'type': 'new_offer', 'title': 'New offer received', 'body': 'Bilal offered Rs 1,500.',
               'data': {'request_id': 11, 'offer_id': 3}, 'created_at': '2026-12-21T07:00:00Z'},
    }));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('New offer received'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('customer: My requests reloads when a job or offer changes', (tester) async {
    screen(tester, const Size(400, 860));
    final h = await signedIn(tester);
    h.backend.on('GET /requests/', (_) => ok({'count': 1, 'next': null, 'previous': null, 'results': [requestJson()]}));
    GoRouter.of(tester.element(find.byType(HomeShell))).go('/requests');
    await tester.pumpAndSettle();
    final before = h.backend.callsTo('GET /requests/').length;
    expect(before, greaterThan(0));

    channels.single.server.add(jsonEncode({'type': 'refresh', 'data': {'what': 'offers', 'request_id': 11}}));
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('GET /requests/').length, greaterThan(before));
  });
}
