import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/models/admin_models.dart';
import 'package:kaamnow/models/models.dart';
import 'package:kaamnow/ui/account/business_screen.dart';
import 'package:kaamnow/ui/admin/admin_shell.dart';
import 'package:kaamnow/ui/bookings/booking_detail_screen.dart';
import 'package:kaamnow/ui/customer/new_request_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_test.dart' show adminHarness, paged, pumpAdmin;
import 'favourites_test.dart' show tall;
import 'helpers.dart';
import 'promos_test.dart' show pumpScreen;

Map<String, dynamic> businessJson({String status = 'active', bool billing = true, String role = 'owner'}) => {
  'id': 4,
  'name': 'Lahore Bakers',
  'contact_phone': '',
  'email': 'accounts@bakers.pk',
  'billing_address': '',
  'ntn': '',
  'status': status,
  'monthly_billing': billing,
  'credit_limit': '50000.00',
  'admin_note': '',
  'my_role': role,
  'members': role == 'staff'
      ? []
      : [
          {'id': 1, 'full_name': 'Ayesha Khan', 'phone': '+923001234567', 'role': 'owner'},
          {'id': 2, 'full_name': 'Ali Raza', 'phone': '+923011112222', 'role': 'staff'},
        ],
  'addresses': [
    {
      'id': 8,
      'name': 'Main branch',
      'address': 'Shop 3, MM Alam Road',
      'area': 'Gulberg',
      'latitude': '31.510000',
      'longitude': '74.350000',
    },
  ],
  'balance': role == 'staff' ? null : {'unbilled': '4500.00', 'unpaid': '0.00', 'total': '4500.00'},
};

Map<String, dynamic> invoiceJson({String status = 'open'}) => {
  'id': 6,
  'number': 'KNB-4-202611-1',
  'business': 4,
  'business_name': 'Lahore Bakers',
  'period_end': '2026-11-30',
  'amount': '4500.00',
  'jobs_count': 2,
  'due_date': '2026-12-15',
  'status': status,
  'paid_at': status == 'paid' ? '2026-12-02T10:00:00Z' : null,
  'paid_reference': status == 'paid' ? 'HBL-1' : '',
};

void main() {
  setUpAll(() => initializeDateFormatting());

  test('business models parse', () {
    final b = Business.fromJson(businessJson());
    expect(b.isActive && b.canManage && b.isOwner, isTrue);
    expect(b.members, hasLength(2));
    expect(b.addresses.single.latitude, 31.51);
    expect(b.balance!.unbilled, '4500.00');
    final staff = Business.fromJson(businessJson(role: 'staff'));
    expect(staff.canManage, isFalse);
    expect(staff.balance, isNull);
    final booking = Booking.fromJson({
      ...bookingJson(),
      'business': {'id': 4, 'name': 'Lahore Bakers', 'monthly_billing': true},
    });
    expect(booking.businessBilling, isTrue);
    expect(booking.businessName, 'Lahore Bakers');
    expect(Booking.fromJson(bookingJson()).businessBilling, isFalse);
    final inv = BusinessInvoice.fromJson({
      ...invoiceJson(),
      'lines': [
        {
          'booking_id': 21,
          'date': '2026-11-20T10:00:00Z',
          'service': 'Plumber',
          'title': 'Fix tap',
          'booked_by': 'Ali',
          'worker': 'Bilal',
          'amount': '2000.00',
        },
      ],
    });
    expect(inv.lines.single.bookedBy, 'Ali');
    expect(
      AdminBusiness.fromJson({...businessJson(), 'owner_name': 'Ayesha', 'members_count': 2}).balance.unbilled,
      '4500.00',
    );
  });

  testWidgets('a customer with no business opens one', (tester) async {
    tall(tester);
    var opened = false;
    final h = await pumpScreen(
      tester,
      const BusinessScreen(),
      setup: (h) {
        h.backend.on(
          'GET /business/',
          (_) => opened
              ? ok(businessJson(status: 'pending', billing: false))
              : err(404, 'not_in_business', 'You are not part of a business account.'),
        );
        h.backend.on('POST /business/', (_) {
          opened = true;
          return ok(businessJson(status: 'pending', billing: false), status: 201);
        });
        h.backend.on('GET /business/invoices/', (_) => ok([]));
        h.backend.on('GET /business/jobs/', (_) => ok([]));
      },
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('book workers under one account'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-business')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('business-name-field')), 'Lahore Bakers');
    await tester.enterText(find.byKey(const Key('business-email-field')), 'accounts@bakers.pk');
    await tester.tap(find.byKey(const Key('save-business')));
    await tester.pumpAndSettle();
    final body = jsonDecode(h.backend.callsTo('POST /business/').single.body) as Map<String, dynamic>;
    expect(body['name'], 'Lahore Bakers');
    expect(body['email'], 'accounts@bakers.pk');
    expect(find.byKey(const Key('business-name')), findsOneWidget);
    expect(find.textContaining('KaamNow is checking your business account'), findsOneWidget);
  });

  testWidgets('the owner sees the balance, adds a person and opens a bill', (tester) async {
    tall(tester);
    final h = await pumpScreen(
      tester,
      const BusinessScreen(),
      setup: (h) {
        h.backend.on('GET /business/', (_) => ok(businessJson()));
        h.backend.on('GET /business/invoices/', (_) => ok([invoiceJson()]));
        h.backend.on('GET /business/jobs/', (_) => ok([requestJson()]));
        h.backend.on(
          'POST /business/members/',
          (_) => ok({'id': 3, 'full_name': 'Sana', 'phone': '+923022223333', 'role': 'manager'}, status: 201),
        );
        h.backend.on(
          'GET /business/invoices/6/',
          (_) => ok({
            ...invoiceJson(),
            'lines': [
              {
                'booking_id': 21,
                'date': '2026-11-20T10:00:00Z',
                'service': 'Plumber',
                'title': 'Fix tap',
                'booked_by': 'Ali Raza',
                'worker': 'Bilal Ahmed',
                'amount': '2000.00',
              },
            ],
          }),
        );
      },
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Monthly billing is on'), findsOneWidget);
    expect(find.textContaining('Not billed yet: Rs 4,500'), findsOneWidget);
    expect(find.byKey(const Key('member-2')), findsOneWidget);
    expect(find.byKey(const Key('remove-member-1')), findsNothing, reason: 'the owner cannot be removed');
    expect(find.byKey(const Key('leave-business')), findsNothing);

    await tester.tap(find.byKey(const Key('add-person')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('person-save')));
    await tester.pump();
    expect(find.text('Enter a valid phone number'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('person-phone')), '0302 2223333');
    await tester.tap(find.byKey(const Key('person-role')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manager').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('person-save')));
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /business/members/').single.body), {
      'phone': '0302 2223333',
      'role': 'manager',
    });

    await tester.ensureVisible(find.byKey(const Key('bill-6')));
    await tester.tap(find.byKey(const Key('bill-6')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bill-line-21')), findsOneWidget);
    expect(find.textContaining('booked by Ali Raza'), findsOneWidget);
  });

  testWidgets('staff see the places but not people or bills, and can leave', (tester) async {
    tall(tester);
    var member = true;
    final h = await pumpScreen(
      tester,
      const BusinessScreen(),
      setup: (h) {
        h.backend.on(
          'GET /business/',
          (_) => member ? ok(businessJson(role: 'staff')) : err(404, 'not_in_business', 'Not part of a business.'),
        );
        h.backend.on('GET /business/jobs/', (_) => ok([]));
        h.backend.on('POST /business/leave/', (_) {
          member = false;
          return http.Response('', 204);
        });
      },
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('business-address-8')), findsOneWidget);
    expect(find.byKey(const Key('add-person')), findsNothing);
    expect(find.byKey(const Key('add-business-address')), findsNothing);
    expect(h.backend.callsTo('GET /business/invoices/'), isEmpty);
    await tester.ensureVisible(find.byKey(const Key('leave-business')));
    await tester.tap(find.byKey(const Key('leave-business')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave this business').last);
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('POST /business/leave/'), hasLength(1));
    expect(find.byKey(const Key('open-business')), findsOneWidget);
  });

  testWidgets('a member books a job for the business at one of its places', (tester) async {
    tall(tester);
    final h = await pumpScreen(
      tester,
      const NewRequestScreen(categoryId: 1),
      setup: (h) {
        h.backend.on('GET /services/categories/', (_) => ok(paged([])));
        h.backend.on('GET /requests/slots/', (_) => ok([]));
        h.backend.on('GET /addresses/', (_) => ok([]));
        h.backend.on('GET /business/', (_) => ok(businessJson(role: 'staff')));
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('Book for Lahore Bakers'), findsOneWidget);
    expect(find.byKey(const Key('business-place-8')), findsNothing);
    await tester.tap(find.byKey(const Key('req-for-business')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('business-place-8')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(find.byKey(const Key('req-address'))).controller!.text, 'Shop 3, MM Alam Road');
    expect(h.backend.callsTo('GET /requests/slots/').last.url.query, contains('latitude=31.51'));
  });

  testWidgets('a pending business does not offer booking for it', (tester) async {
    tall(tester);
    await pumpScreen(
      tester,
      const NewRequestScreen(categoryId: 1),
      setup: (h) {
        h.backend.on('GET /services/categories/', (_) => ok(paged([])));
        h.backend.on('GET /addresses/', (_) => ok([]));
        h.backend.on('GET /business/', (_) => ok(businessJson(status: 'pending')));
      },
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('req-for-business')), findsNothing);
  });

  testWidgets('a business job can go on the monthly bill', (tester) async {
    tall(tester);
    var paid = false;
    final h = await pumpScreen(
      tester,
      const BookingDetailScreen(id: 21),
      setup: (h) {
        h.backend.on(
          'GET /bookings/21/',
          (_) => ok({
            ...bookingJson(status: 'completed'),
            'business': {'id': 4, 'name': 'Lahore Bakers', 'monthly_billing': true},
          }),
        );
        h.backend.on('GET /bookings/21/messages/', (_) => ok(paged([])));
        h.backend.on('GET /requests/11/', (_) => ok(requestJson(bookingId: 21)));
        h.backend.on(
          'GET /payments/',
          (_) => ok(
            paged(
              paid
                  ? [
                      {
                        'id': 5,
                        'booking': 21,
                        'amount': '2000.00',
                        'method': 'business',
                        'status': 'completed',
                        'reference': 'KN-5',
                      },
                    ]
                  : [],
            ),
          ),
        );
        h.backend.on('POST /payments/', (_) {
          paid = true;
          return ok({
            'id': 5,
            'booking': 21,
            'amount': '2000.00',
            'method': 'business',
            'status': 'completed',
          }, status: 201);
        });
      },
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('pay-business')));
    expect(find.text("Put on Lahore Bakers's monthly bill"), findsOneWidget);
    await tester.tap(find.byKey(const Key('pay-business')));
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /payments/').single.body), {'booking': 21, 'method': 'business'});
    expect(find.text('Payment confirmed.'), findsWidgets);
  });

  testWidgets('an admin approves a business, sets its limit and marks a bill paid', (tester) async {
    final h = await adminHarness();
    var b = {
      ...businessJson(status: 'pending', billing: false),
      'owner_name': 'Ayesha Khan',
      'owner_phone': '+923001234567',
      'members_count': 2,
    };
    var inv = invoiceJson();
    h.backend.on('GET /admin/businesses/', (_) => ok(paged([b])));
    h.backend.on('PATCH /admin/businesses/4/', (req) {
      b = {...b, ...(jsonDecode(req.body) as Map<String, dynamic>)};
      return ok(b);
    });
    h.backend.on('GET /admin/business-invoices/', (_) => ok(paged([inv])));
    h.backend.on('POST /admin/business-invoices/6/mark-paid/', (_) {
      inv = invoiceJson(status: 'paid');
      return ok(inv);
    });
    await pumpAdmin(tester, h);
    expect(adminDestinations.any((d) => d.path == '/admin/businesses'), isTrue);
    GoRouter.of(tester.element(find.byType(AdminShell))).go('/admin/businesses');
    await tester.pumpAndSettle();
    expect(find.text('Lahore Bakers'), findsOneWidget);
    await tester.tap(find.byKey(const Key('approve-business-4')));
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('PATCH /admin/businesses/4/').single.body), {'status': 'active'});

    await tester.tap(find.byKey(const Key('billing-business-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('billing-on')));
    await tester.enterText(find.byKey(const Key('billing-limit')), '80000');
    await tester.tap(find.byKey(const Key('billing-save')));
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('PATCH /admin/businesses/4/').last.body), {
      'monthly_billing': true,
      'credit_limit': '80000.00',
    });
    expect(find.textContaining('limit Rs 80,000'), findsOneWidget);

    await tester.tap(find.text('Unpaid bills'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mark-bill-paid-6')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'HBL-1');
    await tester.pump();
    await tester.tap(find.text('Mark paid').last);
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /admin/business-invoices/6/mark-paid/').single.body), {
      'reference': 'HBL-1',
    });
  });
}
