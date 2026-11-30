import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaamnow/core/install/install_controller.dart';
import 'package:kaamnow/core/push/push_controller.dart';
import 'package:kaamnow/models/admin_models.dart';
import 'package:kaamnow/models/models.dart';
import 'package:kaamnow/ui/admin/admin_shell.dart';
import 'package:kaamnow/ui/worker/job_feed_screen.dart';
import 'package:kaamnow/ui/worker/skill_tests_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'admin_test.dart' show adminHarness, paged, pumpAdmin;
import 'favourites_test.dart' show tall;
import 'helpers.dart';
import 'portfolio_test.dart' show workerProfileJson;
import 'promos_test.dart' show pumpScreen;

Map<String, dynamic> rowJson({String status = 'not_taken', int? percent, String? retryAt}) => {
      'category': 1,
      'category_name': 'Electrician',
      'status': status,
      'attempt_id': status == 'not_taken' ? null : 9,
      'correct': percent == null ? null : 4,
      'total': 5,
      'percent': percent,
      'attempts': status == 'not_taken' ? 0 : 1,
      'retry_at': retryAt,
    };

Map<String, dynamic> attemptJson({bool open = true, bool? passed}) => {
      'id': 9,
      'category': 1,
      'category_name': 'Electrician',
      'total': 2,
      'correct': passed == true ? 2 : 0,
      'percent': passed == true ? 100 : 0,
      'passed': passed,
      'expires_at': DateTime.now().add(const Duration(minutes: 15)).toUtc().toIso8601String(),
      'submitted_at': open ? null : DateTime.now().toUtc().toIso8601String(),
      'retry_at': null,
      'questions': open
          ? [
              {'id': 1, 'text': 'Which wire is earth?', 'choices': ['Red', 'Green', 'Black']},
              {'id': 2, 'text': 'First step before a socket?', 'choices': ['Breaker off', 'Nothing']},
            ]
          : [],
    };

void main() {
  setUpAll(() => initializeDateFormatting());

  test('skills test models parse', () {
    final s = SkillTests.fromJson({'enabled': true, 'questions': 5, 'pass_percent': 70, 'minutes': 15,
      'tests': [rowJson(status: 'failed', percent: 40, retryAt: '2026-12-01T10:00:00Z')]});
    expect(s.tests.single.status, 'failed');
    expect(s.tests.single.retryAt, isNotNull);
    final a = SkillTestAttempt.fromJson(attemptJson());
    expect(a.questions.first.choices, ['Red', 'Green', 'Black']);
    expect(a.passed, isNull);
    final p = WorkerProfile.fromJson({...workerProfileJson(), 'skill_tests_missing': [{'id': 1, 'name': 'Electrician'}]});
    expect(p.skillTestsMissing, ['Electrician']);
    final w = AdminWorker.fromJson({...workerProfileJson(), 'skill_tests': [rowJson(status: 'passed', percent: 80)]});
    expect(w.skillTestsPassed, isTrue);
  });

  testWidgets('a new worker who still needs a test sees it on the job feed', (tester) async {
    await pumpScreen(tester,
        MultiProvider(providers: [
          ChangeNotifierProvider(create: (_) => PushController(bannerDismissed: true)),
          ChangeNotifierProvider(create: (_) => InstallController(bannerDismissed: true)),
        ], child: const JobFeedScreen(refreshEvery: Duration(seconds: 20))), role: 'worker', setup: (h) {
      h.backend.on('GET /workers/me/', (_) => ok({
            ...workerProfileJson(), 'verification_status': 'pending', 'documents_uploaded': ['cnic_back', 'cnic_front'],
            'skill_tests_missing': [{'id': 1, 'name': 'Electrician'}],
          }));
      h.backend.on('GET /requests/', (_) => ok(paged([])));
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('skill-test-needed')), findsOneWidget);
    expect(find.textContaining('Pass a short quiz for Electrician'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the worker takes the test, must answer everything, and sees the result', (tester) async {
    tall(tester);
    var rows = [rowJson()];
    final h = await pumpScreen(tester, const SkillTestsScreen(), role: 'worker', setup: (h) {
      h.backend.on('GET /workers/me/skill-tests/', (_) =>
          ok({'enabled': true, 'questions': 5, 'pass_percent': 70, 'minutes': 15, 'tests': rows}));
      h.backend.on('POST /workers/me/skill-tests/start/', (_) => ok(attemptJson(), status: 201));
      h.backend.on('POST /workers/me/skill-tests/9/submit/', (_) {
        rows = [rowJson(status: 'passed', percent: 100)];
        return ok(attemptJson(open: false, passed: true));
      });
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('need 70% to pass'), findsOneWidget);
    expect(find.text('Not taken yet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('skill-start-1')));
    await tester.pumpAndSettle();
    expect(find.text('Which wire is earth?'), findsOneWidget);
    expect(find.byKey(const Key('quiz-time')), findsOneWidget);
    await tester.tap(find.byKey(const Key('q0-c1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('quiz-submit')));
    await tester.pump();
    expect(find.text('Answer every question first.'), findsOneWidget);
    expect(h.backend.callsTo('POST /workers/me/skill-tests/9/submit/'), isEmpty);

    await tester.tap(find.byKey(const Key('q1-c0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('quiz-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final body = jsonDecode(h.backend.callsTo('POST /workers/me/skill-tests/9/submit/').single.body);
    expect(body, {'answers': [1, 0]});
    expect(find.byKey(const Key('quiz-result')), findsOneWidget);
    expect(find.text('You passed!'), findsOneWidget);
    expect(find.text('2 of 2 right.'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Passed · 100%'), findsOneWidget);
    expect(find.byKey(const Key('skill-start-1')), findsNothing);
  });

  testWidgets('a failed test waits before it can be tried again', (tester) async {
    tall(tester);
    final later = DateTime.now().add(const Duration(hours: 20)).toUtc().toIso8601String();
    await pumpScreen(tester, const SkillTestsScreen(), role: 'worker', setup: (h) {
      h.backend.on('GET /workers/me/skill-tests/', (_) => ok({'enabled': true, 'questions': 5, 'pass_percent': 70,
            'minutes': 15, 'tests': [rowJson(status: 'failed', percent: 40, retryAt: later)]}));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Not passed · 40%'), findsOneWidget);
    expect(find.textContaining('Try again from'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('skill-start-1'))).onPressed, isNull);
  });

  testWidgets('an admin adds a question with the right answer marked', (tester) async {
    final h = await adminHarness();
    final qs = <Map<String, dynamic>>[];
    h.backend.on('GET /admin/skill-questions/', (_) => ok(qs));
    h.backend.on('GET /services/categories/', (_) => ok(paged([
          {'id': 1, 'name': 'Electrician', 'slug': 'electrician', 'is_active': true},
        ])));
    h.backend.on('POST /admin/skill-questions/', (req) {
      final b = jsonDecode(req.body) as Map<String, dynamic>;
      final made = {...b, 'id': 3, 'category_name': 'Electrician'};
      qs.add(made);
      return ok(made, status: 201);
    });
    await pumpAdmin(tester, h);
    expect(adminDestinations.any((d) => d.path == '/admin/skill-questions'), isTrue);
    GoRouter.of(tester.element(find.byType(AdminShell))).go('/admin/skill-questions');
    await tester.pumpAndSettle();
    expect(find.textContaining('No questions yet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('new-question')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('q-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Electrician').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('q-text')), 'Which wire is earth?');
    await tester.enterText(find.byKey(const Key('q-choice-0')), 'Red');
    await tester.tap(find.byKey(const Key('q-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('q-error')), findsOneWidget, reason: 'needs two answers');

    await tester.enterText(find.byKey(const Key('q-choice-1')), 'Green');
    await tester.enterText(find.byKey(const Key('q-choice-ur-1')), 'ہری');
    await tester.tap(find.byKey(const Key('q-correct-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('q-save')));
    await tester.pumpAndSettle();
    final body = jsonDecode(h.backend.callsTo('POST /admin/skill-questions/').single.body) as Map<String, dynamic>;
    expect(body['category'], 1);
    expect(body['choices'], ['Red', 'Green']);
    expect(body['choices_ur'], ['', 'ہری']);
    expect(body['correct_choice'], 1);
    expect(find.textContaining('right answer: Green'), findsOneWidget);
  });
}
