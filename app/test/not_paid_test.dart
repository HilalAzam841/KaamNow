import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/models/admin_models.dart';
import 'package:kaamnow/ui/bookings/booking_detail_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_test.dart' show paged;
import 'favourites_test.dart' show tall;
import 'helpers.dart';
import 'promos_test.dart' show pumpScreen;

Map<String, dynamic> finished({String? report, bool canReport = true, DateTime? addedAt}) => {
      ...bookingJson(status: 'completed'),
      'commission': {
        'rate_percent': '10.00', 'commission_amount': '150.00', 'worker_earning': '1350.00', 'status': 'pending',
        'added_at': addedAt?.toUtc().toIso8601String(), 'not_paid_report': report, 'can_report_not_paid': canReport,
      },
    };

void main() {
  setUpAll(() => initializeDateFormatting());

  Future<Harness> open(WidgetTester tester, Map<String, dynamic> Function() booking) {
    tall(tester);
    return pumpScreen(tester, const BookingDetailScreen(id: 21), role: 'worker', setup: (h) {
      h.backend.on('GET /bookings/21/', (_) => ok(booking()));
      h.backend.on('GET /bookings/21/messages/', (_) => ok(paged([])));
      h.backend.on('GET /payments/', (_) => ok(paged([])));
      h.backend.on('GET /requests/11/', (_) => ok(requestJson(bookingId: 21)));
    });
  }

  testWidgets('the worker sees when the commission is added and can say they were not paid', (tester) async {
    var booking = finished(addedAt: DateTime.now().add(const Duration(hours: 5)));
    final h = await open(tester, () => booking);
    await tester.pumpAndSettle();
    expect(find.textContaining('the commission is added to your wallet at'), findsOneWidget);
    h.backend.on('POST /bookings/21/not-paid/', (_) => ok(booking = finished(report: 'open', canReport: false)));
    await tester.ensureVisible(find.byKey(const Key('report-not-paid')));
    await tester.tap(find.byKey(const Key('report-not-paid')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'He left');
    await tester.tap(find.text('Send').last);
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /bookings/21/not-paid/').single.body), {'note': 'He left'});
    expect(find.textContaining('KaamNow is checking'), findsOneWidget);
    expect(find.byKey(const Key('report-not-paid')), findsNothing);
  });

  testWidgets('nothing is offered once it is settled', (tester) async {
    await open(tester, () => finished(canReport: false));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-not-paid')), findsNothing);
    expect(find.byKey(const Key('commission-note')), findsNothing);
  });

  test('admins are told when a complaint holds the commission', () {
    expect(AdminComplaint.fromJson({'id': 1, 'holds_commission': true}).holdsCommission, isTrue);
    expect(AdminComplaint.fromJson({'id': 1}).holdsCommission, isFalse);
  });
}
