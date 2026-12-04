import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/models/admin_models.dart';
import 'package:kaamnow/models/models.dart';
import 'package:kaamnow/ui/account/support_chat_screen.dart';
import 'package:kaamnow/ui/admin/admin_shell.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_test.dart' show adminHarness, paged, pumpAdmin;
import 'favourites_test.dart' show tall;
import 'helpers.dart';
import 'promos_test.dart' show pumpScreen;

Map<String, dynamic> msgJson(int id, String body, {bool staff = false}) => {
      'id': id,
      'from_staff': staff,
      'sender_name': staff ? 'KaamNow support' : 'Ayesha Khan',
      'body': body,
      'created_at': '2026-12-01T10:0$id:00Z',
    };

Map<String, dynamic> chatJson({String status = 'waiting', int unread = 0}) =>
    {'id': 4, 'status': status, 'user_unread': unread, 'last_message_at': '2026-12-01T10:00:00Z'};

Map<String, dynamic> adminChatJson({String status = 'waiting', int unread = 1, bool jobs = false}) => {
      'id': 4,
      'user': 2,
      'user_name': 'Ayesha Khan',
      'user_phone': '+923001234567',
      'user_role': 'customer',
      'status': status,
      'last_message_at': '2026-12-01T10:00:00Z',
      'last_message_preview': 'My worker did not come',
      'admin_unread': unread,
      if (jobs)
        'recent_jobs': [
          {
            'id': 21,
            'title': 'Fan not working',
            'category': 'Electrician',
            'status': 'confirmed',
            'agreed_price': '1500.00',
            'customer_name': 'Ayesha Khan',
            'worker_name': 'Bilal Ahmed',
            'created_at': '2026-11-30T10:00:00Z',
          }
        ],
    };

void main() {
  setUpAll(() => initializeDateFormatting());

  test('support chat models parse', () {
    final m = SupportMessage.fromJson(msgJson(1, 'Hi', staff: true));
    expect(m.fromStaff, isTrue);
    expect(SupportChat.fromJson(chatJson(status: 'closed', unread: 2)).isClosed, isTrue);
    final a = AdminSupportChat.fromJson(adminChatJson(jobs: true));
    expect(a.unread, 1);
    expect(a.recentJobs.single.workerName, 'Bilal Ahmed');
  });

  testWidgets('a customer writes to support and sees the reply', (tester) async {
    tall(tester);
    var msgs = <Map<String, dynamic>>[];
    Map<String, dynamic>? chat;
    final h = await pumpScreen(
      tester,
      const SupportChatScreen(pollEvery: null),
      setup: (h) {
        h.backend.on('GET /support-chat/', (_) => ok({'conversation': chat}));
        h.backend.on('GET /support-chat/messages/', (_) => ok(paged(msgs.reversed.toList())));
        h.backend.on('POST /support-chat/messages/', (req) {
          final m = msgJson(1, (jsonDecode(req.body) as Map)['body'] as String);
          msgs = [m];
          chat = chatJson();
          return ok(m, status: 201);
        });
        h.backend.on('POST /support-chat/read/', (_) => ok({'ok': true}));
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('How can we help?'), findsOneWidget);
    expect(h.backend.callsTo('GET /support-chat/messages/'), isEmpty, reason: 'no chat yet');

    await tester.enterText(find.byKey(const Key('support-input')), 'My worker did not come');
    await tester.tap(find.byKey(const Key('support-send')));
    await tester.pumpAndSettle();
    expect(find.text('My worker did not come'), findsOneWidget);
    expect(find.byKey(const Key('support-waiting')), findsOneWidget);

    msgs = [...msgs, msgJson(2, 'Sorry, we are calling the worker now', staff: true)];
    chat = chatJson(status: 'open', unread: 1);
    // Reopen the screen: it loads the reply and marks it read.
    await tester.pumpWidget(const SizedBox());
    await pumpScreen(tester, const SupportChatScreen(pollEvery: null), setup: (h2) {
      h2.backend.on('GET /support-chat/', (_) => ok({'conversation': chat}));
      h2.backend.on('GET /support-chat/messages/', (_) => ok(paged(msgs.reversed.toList())));
      h2.backend.on('POST /support-chat/read/', (_) => ok({'ok': true}));
    }).then((h2) async {
      await tester.pumpAndSettle();
      expect(find.text('KaamNow support'), findsOneWidget);
      expect(find.text('Sorry, we are calling the worker now'), findsOneWidget);
      expect(find.byKey(const Key('support-waiting')), findsNothing);
      expect(h2.backend.callsTo('POST /support-chat/read/'), hasLength(1));
    });
  });

  testWidgets('a closed chat says so', (tester) async {
    await pumpScreen(tester, const SupportChatScreen(pollEvery: null), role: 'worker', setup: (h) {
      h.backend.on('GET /support-chat/', (_) => ok({'conversation': chatJson(status: 'closed')}));
      h.backend.on('GET /support-chat/messages/', (_) => ok(paged([msgJson(2, 'Done', staff: true), msgJson(1, 'Help')])));
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-closed')), findsOneWidget);
  });

  testWidgets('an admin answers a waiting chat and closes it', (tester) async {
    final h = await adminHarness();
    var status = 'waiting';
    final msgs = [msgJson(1, 'My worker did not come')];
    h.backend.on('GET /admin/support-chats/counts/', (_) => ok({'waiting': status == 'waiting' ? 1 : 0}));
    h.backend.on('GET /admin/support-chats/', (req) {
      final want = req.url.queryParameters['status'];
      return ok(paged([if (want == null || want == status) adminChatJson(status: status)]));
    });
    h.backend.on('GET /admin/support-chats/4/', (_) => ok(adminChatJson(status: status, unread: 0, jobs: true)));
    h.backend.on('GET /admin/support-chats/4/messages/', (_) => ok(paged(msgs.reversed.toList())));
    h.backend.on('POST /admin/support-chats/4/reply/', (req) {
      final m = msgJson(2, (jsonDecode(req.body) as Map)['body'] as String, staff: true);
      msgs.add(m);
      status = 'open';
      return ok(m, status: 201);
    });
    h.backend.on('POST /admin/support-chats/4/close/', (_) {
      status = 'closed';
      return ok(adminChatJson(status: status));
    });
    await pumpAdmin(tester, h);
    expect(adminDestinations.any((d) => d.path == '/admin/support'), isTrue);
    GoRouter.of(tester.element(find.byType(AdminShell))).go('/admin/support');
    await tester.pumpAndSettle();
    expect(find.text('Waiting (1)'), findsOneWidget);
    expect(find.textContaining('My worker did not come'), findsOneWidget);

    await tester.tap(find.byKey(const Key('support-chat-4')));
    await tester.pumpAndSettle();
    expect(find.text('Support chat: Ayesha Khan'), findsOneWidget);
    expect(find.byKey(const Key('support-job-21')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('admin-support-input')), 'We are calling the worker now');
    await tester.tap(find.byKey(const Key('admin-support-send')));
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /admin/support-chats/4/reply/').single.body),
        {'body': 'We are calling the worker now'});
    expect(find.text('We are calling the worker now'), findsOneWidget);

    await tester.tap(find.byKey(const Key('support-close')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close chat').last);
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('POST /admin/support-chats/4/close/'), hasLength(1));
    expect(find.byKey(const Key('support-close')), findsNothing);
    // Leave without timers running.
    await tester.pumpWidget(const SizedBox());
  });
}
