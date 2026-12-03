import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/app.dart';
import 'package:kaamnow/core/voice.dart';
import 'package:kaamnow/l10n/gen/app_localizations_en.dart';
import 'package:kaamnow/models/models.dart';
import 'package:kaamnow/ui/admin/admin_shell.dart';
import 'package:kaamnow/ui/bookings/chat_screen.dart';
import 'package:kaamnow/ui/shell/about_screen.dart';
import 'package:kaamnow/ui/shell/home_shell.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_test.dart' show paged;
import 'helpers.dart';
import 'promos_test.dart' show pumpScreen;
import 'voice_and_call_test.dart' show FakePlayer, FakeRecorder;

void screen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<Harness> signedIn(WidgetTester tester, {String role = 'customer', String name = 'Ayesha Khan'}) async {
  final h = Harness(access: 'A', refresh: 'R');
  h.backend.on('GET /app/config/', (_) => ok(configJson()));
  h.backend.on('GET /auth/me/', (_) => ok({...userJson(role: role, name: name), 'avatar': null}));
  h.backend.on('GET /notifications/unread-count/', (_) => ok({'unread': 2}));
  h.backend.on('GET /services/categories/', (_) => ok([]));
  await tester.pumpWidget(KaamNowApp(session: h.session));
  await h.session.restore();
  await tester.pumpAndSettle();
  return h;
}

void main() {
  setUpAll(() => initializeDateFormatting());

  group('which tab a page belongs to', () {
    final t = AppLocalizationsEn();
    test('detail pages keep their tab highlighted', () {
      final c = customerTabs(t);
      expect(tabIndexFor('/', c), 0);
      expect(tabIndexFor('/requests/11', c), 1);
      expect(tabIndexFor('/requests/new', c), 1);
      expect(tabIndexFor('/bookings/21/chat', c), 2);
      expect(tabIndexFor('/about', c), 3);
      expect(tabIndexFor('/workers/7', c), 0, reason: 'browsing a worker belongs to Home');
      expect(tabIndexFor('/addresses', c), 4, reason: 'settings belong to Account');
      final w = workerTabs(t);
      expect(tabIndexFor('/jobs/11', w), 0);
      expect(tabIndexFor('/offers', w), 1);
      expect(tabIndexFor('/worker/earnings', w), 4);
      // On wide screens the side menu highlights the shortcut itself.
      final items = [...w, ...workerShortcuts(t)];
      expect(items[matchNav('/worker/earnings/report', items)].path, '/worker/earnings');
      expect(matchNav('/bookingsX', items), -1);
    });
  });

  testWidgets('phone: top bar with photo and name, tabs at the bottom on every page', (tester) async {
    screen(tester, const Size(400, 860));
    await signedIn(tester);
    expect(find.byKey(const Key('shell-narrow')), findsOneWidget);
    expect(find.byKey(const Key('shell-avatar')), findsOneWidget);
    expect(find.text('Ayesha'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('2'), findsOneWidget, reason: 'unread alerts on the bell');

    await tester.tap(find.byKey(const Key('nav-about')));
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsOneWidget);
    expect(find.text('About KaamNow'), findsOneWidget);
    expect(find.textContaining('Post the job you need done'), findsOneWidget);

    // A booking page (outside the tabs before) keeps the layout and the Bookings tab.
    GoRouter.of(tester.element(find.byType(HomeShell))).go('/bookings/21');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shell-avatar')), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 2);

    // The chat uses the whole screen.
    GoRouter.of(tester.element(find.byType(HomeShell))).go('/bookings/21/chat');
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byKey(const Key('shell-avatar')), findsOneWidget);
  });

  testWidgets('website: side menu and the full name and role at the top', (tester) async {
    screen(tester, const Size(1440, 900));
    final h = await signedIn(tester, role: 'worker', name: 'Bilal Ahmed');
    expect(find.byKey(const Key('shell-wide')), findsOneWidget);
    expect(find.byKey(const Key('shell-side-menu')), findsOneWidget);
    expect(find.byKey(const Key('shell-user-name')), findsOneWidget);
    expect(find.text('Bilal Ahmed'), findsWidgets);
    expect(find.text('Worker'), findsWidgets);
    expect(find.text('Earnings'), findsOneWidget, reason: 'worker shortcuts in the side menu');

    GoRouter.of(tester.element(find.byType(HomeShell))).go('/jobs/11');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shell-side-menu')), findsOneWidget);

    // The profile menu logs out.
    await tester.tap(find.byKey(const Key('profile-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Signed in as Worker'), findsOneWidget);
    h.backend.on('POST /auth/logout/', (_) => ok({}));
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('admin: photo and name at the top of the dashboard', (tester) async {
    screen(tester, const Size(1440, 900));
    await signedIn(tester, role: 'admin', name: 'Sara Admin');
    expect(find.byType(AdminShell), findsOneWidget);
    expect(find.byKey(const Key('shell-avatar')), findsOneWidget);
    expect(find.byKey(const Key('shell-user-name')), findsOneWidget);
    expect(find.text('Sara Admin'), findsWidgets);
  });

  group('voice messages in chat', () {
    late FakeRecorder recorder;
    setUp(() {
      recorder = FakeRecorder();
      makeVoiceRecorder = () => recorder;
      makeVoicePlayer = FakePlayer.new;
      FakePlayer.played.clear();
    });

    void chat(Harness h, List<Map<String, dynamic>> messages) {
      h.backend.on('GET /bookings/21/', (_) => ok(bookingJson(status: 'on_the_way')));
      h.backend.on('GET /bookings/21/messages/', (_) => ok(paged(messages)));
      h.backend.on('POST /bookings/21/messages/read/', (_) => ok({}));
    }

    Map<String, dynamic> voiceMessage(int id, {bool mine = false}) => {
          'id': id,
          'booking': 21,
          'sender': mine ? 1 : 9,
          'body': '',
          'voice': {'seconds': 7, 'content_type': 'audio/mp4', 'url': '/api/v1/bookings/21/messages/$id/voice/'},
          'is_read': false,
          'is_mine': mine,
          'created_at': '2026-12-03T10:00:00Z',
        };

    test('parses the voice part of a message', () {
      final m = ChatMessage.fromJson(voiceMessage(5));
      expect((m.voice!.seconds, m.voice!.url), (7, '/api/v1/bookings/21/messages/5/voice/'));
      expect(ChatMessage.fromJson({...voiceMessage(6), 'voice': null}).voice, isNull);
    });

    testWidgets('plays a voice message from the other side', (tester) async {
      await pumpScreen(tester, const ChatScreen(bookingId: 21), setup: (h) {
        chat(h, [voiceMessage(5)]);
        h.backend.on('GET /bookings/21/messages/5/voice/', (_) => http.Response.bytes([1, 2, 3], 200,
            headers: {'content-type': 'audio/mp4'}));
      });
      await tester.pumpAndSettle();
      expect(find.text('Voice message'), findsOneWidget);
      expect(find.text('0:07'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-voice-toggle')));
      await tester.pumpAndSettle();
      expect(FakePlayer.played.single.$2, 'audio/mp4');
    });

    testWidgets('records and sends a voice message; the mic turns into send while typing', (tester) async {
      final h = await pumpScreen(tester, const ChatScreen(bookingId: 21), setup: (h) {
        chat(h, []);
        h.backend.on('POST /bookings/21/messages/voice/', (_) => ok(voiceMessage(8, mine: true), status: 201));
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-mic')), findsOneWidget);
      expect(find.byKey(const Key('chat-send')), findsNothing);
      await tester.enterText(find.byKey(const Key('chat-input')), 'hello');
      await tester.pump();
      expect(find.byKey(const Key('chat-send')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('chat-input')), '');
      await tester.pump();

      await tester.tap(find.byKey(const Key('chat-mic')));
      await tester.pump();
      expect(find.byKey(const Key('chat-recording')), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Recording… 0:02'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-voice-send')));
      await tester.pumpAndSettle();

      final call = h.backend.callsTo('POST /bookings/21/messages/voice/').single;
      expect(call.headers['content-type'], startsWith('multipart/form-data'));
      expect(utf8.decode(call.bodyBytes, allowMalformed: true), contains('name="seconds"'));
      expect(find.byKey(const Key('chat-voice-player')), findsOneWidget);
      expect(find.byKey(const Key('chat-recording')), findsNothing);
    });

    testWidgets('a recording can be thrown away', (tester) async {
      final h = await pumpScreen(tester, const ChatScreen(bookingId: 21), setup: (h) => chat(h, []));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-mic')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('chat-voice-cancel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-mic')), findsOneWidget);
      expect(h.backend.callsTo('POST /bookings/21/messages/voice/'), isEmpty);
    });
  });
}
