import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/core/locale_controller.dart';
import 'package:kaamnow/l10n/l10n.dart';
import 'package:kaamnow/models/models.dart';
import 'package:kaamnow/ui/bookings/booking_detail_screen.dart';
import 'package:kaamnow/ui/bookings/bookings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'admin_test.dart' show paged;
import 'favourites_test.dart' show tall;
import 'helpers.dart';
import 'promos_test.dart' show pumpScreen;

Map<String, dynamic> working({bool finished = false}) => {
      ...bookingJson(status: 'in_progress'),
      'worker_finished_at': finished ? '2026-11-28T10:00:00Z' : null,
      'auto_complete_at': finished ? '2026-11-29T10:00:00Z' : null,
    };

void main() {
  setUpAll(() => initializeDateFormatting());

  void common(Harness h, Map<String, dynamic> Function() booking) {
    h.backend.on('GET /bookings/21/', (_) => ok(booking()));
    h.backend.on('GET /bookings/21/messages/', (_) => ok(paged([])));
    h.backend.on('GET /payments/', (_) => ok(paged([])));
    h.backend.on('GET /requests/11/', (_) => ok(requestJson(bookingId: 21)));
  }

  test('finished and auto-complete times parse', () {
    final b = Booking.fromJson(working(finished: true));
    expect(b.workerFinishedAt, isNotNull);
    expect(b.autoCompleteAt!.toUtc(), DateTime.utc(2026, 11, 29, 10));
    expect(Booking.fromJson(bookingJson()).workerFinishedAt, isNull);
  });

  testWidgets('no completion code anywhere: the customer has one Job completed button', (tester) async {
    tall(tester);
    var status = 'in_progress';
    final h = await pumpScreen(tester, const BookingDetailScreen(id: 21), setup: (h) {
      common(h, () => status == 'completed' ? bookingJson(status: 'completed') : working());
      h.backend.on('POST /bookings/21/complete/', (_) {
        status = 'completed';
        return ok(bookingJson(status: 'completed'));
      });
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('issue-otp')), findsNothing);
    expect(find.textContaining('code'), findsNothing);
    expect(find.text('Job completed'), findsOneWidget);
    expect(find.byKey(const Key('not-finished')), findsNothing, reason: 'the worker has not said finished');

    await tester.ensureVisible(find.byKey(const Key('confirm-complete')));
    await tester.tap(find.byKey(const Key('confirm-complete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete').last);
    await tester.pumpAndSettle();
    final post = h.backend.callsTo('POST /bookings/21/complete/').single;
    expect(jsonDecode(post.body), {'confirm': true});
    expect(find.byKey(const Key('confirm-complete')), findsNothing);
  });

  testWidgets('the customer sees the worker finished and can say it is not done', (tester) async {
    tall(tester);
    var finished = true;
    final h = await pumpScreen(tester, const BookingDetailScreen(id: 21), setup: (h) {
      common(h, () => working(finished: finished));
      h.backend.on('POST /bookings/21/not-finished/', (_) {
        finished = false;
        return ok(working());
      });
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('says the work is finished'), findsOneWidget);
    expect(find.textContaining('completes on its own'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('not-finished')));
    await tester.tap(find.byKey(const Key('not-finished')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), 'The tap still leaks');
    await tester.pump();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Send')));
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /bookings/21/not-finished/').single.body),
        {'reason': 'The tap still leaks'});
    expect(find.text('The worker has been told.'), findsOneWidget);
    expect(find.byKey(const Key('not-finished')), findsNothing);
    expect(find.byKey(const Key('confirm-complete')), findsOneWidget, reason: 'the customer can still complete');
  });

  testWidgets('the worker says finished, then can remind the customer', (tester) async {
    tall(tester);
    var finished = false;
    final h = await pumpScreen(tester, const BookingDetailScreen(id: 21), role: 'worker', setup: (h) {
      common(h, () => working(finished: finished));
      h.backend.on('POST /bookings/21/finished/', (_) {
        finished = true;
        return ok(working(finished: true));
      });
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('complete-otp')), findsNothing);
    expect(find.byKey(const Key('confirm-complete')), findsNothing, reason: 'only the customer completes');

    await tester.ensureVisible(find.byKey(const Key('worker-finished')));
    await tester.tap(find.byKey(const Key('worker-finished')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text("I've finished the job")));
    await tester.pumpAndSettle();
    expect(find.text('The customer has been asked to confirm.'), findsOneWidget);
    expect(find.byKey(const Key('waiting-customer-done')), findsOneWidget);
    expect(find.byKey(const Key('worker-finished')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('remind-customer')));
    await tester.tap(find.byKey(const Key('remind-customer')));
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('POST /bookings/21/finished/'), hasLength(2));
    expect(find.text('Reminder sent.'), findsOneWidget);
  });

  for (final step in ['confirmed', 'on_the_way', 'arrived']) {
    testWidgets('the customer can tap Job completed before the worker starts work ($step)', (tester) async {
      tall(tester);
      await pumpScreen(tester, const BookingDetailScreen(id: 21), setup: (h) {
        common(h, () => bookingJson(status: step));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirm-complete')), findsOneWidget);
      expect(find.byKey(const Key('not-finished')), findsNothing);
    });
  }

  testWidgets('opened after completing from the list, the booking asks for the rating', (tester) async {
    tall(tester);
    await pumpScreen(tester, const BookingDetailScreen(id: 21, askRating: true), setup: (h) {
      common(h, () => bookingJson(status: 'completed'));
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('submit-review')), findsOneWidget, reason: 'rating dialog opened by itself');
  });

  Future<(Harness, List<String>)> pumpBookings(WidgetTester tester, {String role = 'customer'}) async {
    final h = Harness(access: 'A', refresh: 'R');
    var status = 'on_the_way';
    h.backend.on('GET /bookings/', (_) => ok(paged([bookingJson(status: status)])));
    h.backend.on('POST /bookings/21/complete/', (_) {
      status = 'completed';
      return ok(bookingJson(status: 'completed'));
    });
    h.backend.on('GET /app/config/', (_) => ok(configJson()));
    h.backend.on('GET /auth/me/', (_) => ok(userJson(role: role)));
    await h.session.restore();
    final opened = <String>[];
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const BookingsScreen()),
      GoRoute(path: '/bookings/:id', builder: (_, s) {
        opened.add(s.uri.toString());
        return const Scaffold(body: Text('detail'));
      }),
    ]);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: h.session),
        ChangeNotifierProvider(create: (_) => LocaleController()),
      ],
      child: MaterialApp.router(localizationsDelegates: AppLocalizations.localizationsDelegates, routerConfig: router),
    ));
    await tester.pumpAndSettle();
    return (h, opened);
  }

  testWidgets('Bookings tab: the customer taps Job completed on the card and is asked to rate', (tester) async {
    tall(tester);
    final (h, opened) = await pumpBookings(tester);
    expect(find.byKey(const Key('list-complete-21')), findsOneWidget);
    await tester.tap(find.byKey(const Key('list-complete-21')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete').last);
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /bookings/21/complete/').single.body), {'confirm': true});
    expect(opened, ['/bookings/21?rate=1']);
  });

  testWidgets('Bookings tab: no Job completed button for the worker', (tester) async {
    tall(tester);
    await pumpBookings(tester, role: 'worker');
    expect(find.byKey(const Key('booking-21')), findsOneWidget);
    expect(find.byKey(const Key('list-complete-21')), findsNothing);
  });

  testWidgets('a finished booking asks how the service was, with a word for each star', (tester) async {
    tall(tester);
    var reviewed = false;
    final h = await pumpScreen(tester, const BookingDetailScreen(id: 21), setup: (h) {
      common(h, () => {...bookingJson(status: 'completed'), 'has_review': reviewed});
      h.backend.on('POST /reviews/', (_) {
        reviewed = true;
        return ok({'id': 5, 'rating': 4, 'comment': 'On time and neat'});
      });
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('review-card')), findsOneWidget);
    expect(find.textContaining('service?'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('leave-review')));
    await tester.tap(find.byKey(const Key('leave-review')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.textContaining('service?')), findsOneWidget);
    expect(find.text('Excellent'), findsOneWidget);
    await tester.tap(find.byKey(const Key('star-4')));
    await tester.pump();
    expect(find.text('Good'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('review-comment')), 'On time and neat');
    await tester.tap(find.byKey(const Key('submit-review')));
    await tester.pumpAndSettle();
    final body = jsonDecode(h.backend.callsTo('POST /reviews/').single.body) as Map;
    expect(body['rating'], 4);
    expect(body['comment'], 'On time and neat');
    expect(find.byKey(const Key('review-card')), findsNothing);
    expect(find.byKey(const Key('reviewed')), findsOneWidget);
  });

  testWidgets('Completed list: a Rate button on bookings without a review', (tester) async {
    tall(tester);
    final (h, opened) = await pumpBookings(tester);
    h.backend.on('GET /bookings/', (req) => ok(paged([
          if (req.url.queryParameters['status'] == 'completed') ...[
            {...bookingJson(id: 21, status: 'completed'), 'has_review': false},
            {...bookingJson(id: 22, status: 'completed'), 'has_review': true},
          ],
        ])));
    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('list-review-21')), findsOneWidget);
    expect(find.byKey(const Key('list-review-22')), findsNothing);
    await tester.tap(find.byKey(const Key('list-review-21')));
    await tester.pumpAndSettle();
    expect(opened, ['/bookings/21?rate=1']);
  });
}
