import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kaamnow/app.dart';
import 'package:kaamnow/core/locale_controller.dart';
import 'package:kaamnow/legal/legal_text.dart';
import 'package:kaamnow/models/models.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<Harness> open(WidgetTester tester, String route,
    {bool signedIn = true, String role = 'customer', String language = 'en', Map<String, dynamic>? check}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = signedIn ? Harness(access: 'A', refresh: 'R') : Harness();
  h.backend
    ..on('GET /app/config/', (_) => ok({...configJson(), 'support': {'email': 'help@kaam.test', 'phone': '0300 1112223'},
          'worker_fees': {'commission_percent': '12.50', 'paid_plans': false}}))
    ..on('GET /auth/me/', (_) => ok({...userJson(role: role), 'language': language}))
    ..on('GET /notifications/unread-count/', (_) => ok({'unread': 0}))
    ..on('GET /auth/delete-account/', (_) => ok(check ?? {'can_delete': true, 'blockers': []}));
  await tester.pumpWidget(KaamNowApp(session: h.session, locale: LocaleController(initial: language)));
  await h.session.restore();
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
  await tester.pumpAndSettle();
  return h;
}

void main() {
  testWidgets('deleting: password, a last question, then signed out with a goodbye', (tester) async {
    final h = await open(tester, '/delete-account');
    h.backend.on('POST /auth/delete-account/', (_) => ok(null));

    await tester.tap(find.byKey(const Key('delete-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsNothing, reason: 'the password comes first');

    await tester.enterText(find.byKey(const Key('delete-password')), 'secret-pass-1');
    await tester.tap(find.byKey(const Key('delete-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(h.backend.callsTo('POST /auth/delete-account/'), isEmpty);

    await tester.tap(find.byKey(const Key('delete-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(jsonDecode(h.backend.callsTo('POST /auth/delete-account/').single.body), {'password': 'secret-pass-1'});
    expect(find.byKey(const Key('delete-done')), findsOneWidget);
    expect(h.session.isSignedIn, isFalse);
    expect(h.tokens.access, isNull);
  });

  testWidgets('a wrong password is shown and the account stays', (tester) async {
    final h = await open(tester, '/delete-account');
    h.backend.on('POST /auth/delete-account/',
        (_) => err(400, 'validation_error', 'x', {'password': ['The password is incorrect.']}));
    await tester.enterText(find.byKey(const Key('delete-password')), 'wrong');
    await tester.tap(find.byKey(const Key('delete-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('The password is incorrect.'), findsOneWidget);
    expect(h.session.isSignedIn, isTrue);
  });

  testWidgets('unfinished things are listed instead of the form', (tester) async {
    await open(tester, '/delete-account', check: {
      'can_delete': false,
      'blockers': [
        {'code': 'active_booking', 'message': 'You have a booking that is not finished.'},
      ],
    });
    expect(find.text('You have a booking that is not finished.'), findsOneWidget);
    expect(find.byKey(const Key('delete-submit')), findsNothing);
    expect(find.textContaining('help@kaam.test'), findsOneWidget);
  });

  testWidgets('without the app: the web page explains, then asks to log in and comes back', (tester) async {
    final h = await open(tester, '/delete-account', signedIn: false);
    h.backend.on('POST /auth/login/', (_) => ok({'user': userJson(), 'tokens': {'access': 'A', 'refresh': 'R'}}));
    expect(find.byKey(const Key('delete-submit')), findsNothing);
    await tester.tap(find.byKey(const Key('delete-login')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-phone')), '03001234567');
    await tester.enterText(find.byKey(const Key('login-password')), 'secret-pass-1');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete-submit')), findsOneWidget);
  });

  testWidgets('the policies open signed out, in both languages, with the contact and commission', (tester) async {
    await open(tester, '/privacy', signedIn: false);
    expect(find.textContaining('KaamNow is run by KaamKaj'), findsOneWidget);
    expect(find.textContaining('help@kaam.test'), findsOneWidget);
    await open(tester, '/terms', signedIn: false, language: 'ur');
    expect(find.textContaining('کام کاج'), findsOneWidget);
    expect(find.textContaining('12.5%'), findsOneWidget);
  });

  testWidgets('the account page links to the policies and deletion, and hides plans that are off', (tester) async {
    await open(tester, '/account', role: 'worker');
    for (final key in ['account-privacy', 'account-terms', 'account-delete']) {
      expect(find.byKey(Key(key), skipOffstage: false), findsOneWidget, reason: key);
    }
    expect(find.byIcon(Icons.workspace_premium), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('account-delete')));
    await tester.tap(find.byKey(const Key('account-delete')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete-password')), findsOneWidget);
  });

  testWidgets('signing up as a worker says it is free and what the commission is', (tester) async {
    await open(tester, '/register', signedIn: false);
    expect(find.textContaining('18 or older'), findsOneWidget);
    expect(find.byKey(const Key('reg-fee-hint')), findsNothing);
    await tester.tap(find.text('Offer services'));
    await tester.pumpAndSettle();
    expect(find.textContaining('KaamNow takes 12.5% of your price'), findsOneWidget);
  });

  test('both languages have the same sections and the server decides the numbers', () {
    final facts = LegalFacts(commissionPercent: '7');
    int count(String text, String start) => text.split('\n').where((l) => l.startsWith(start)).length;
    for (final text in [privacyPolicy, termsOfUse]) {
      for (final start in ['# ', '- ', '- **']) {
        expect(count(text('ur', facts), start), count(text('en', facts), start), reason: start);
      }
    }
    expect(termsOfUse('en', facts), contains('takes a 7% commission'));
    expect(termsOfUse('en', facts), contains('In force from 2 January 2027.'));
    expect(privacyPolicy('en', facts), contains('KaamKaj, House 45, Peer Mansoor Colony, GCP Society, Lahore.'));
    expect(ClientConfig.fromJson(configJson()).commissionPercent, '10');
  });
}
