import 'package:flutter_test/flutter_test.dart';
import 'package:kaamnow/core/install/install_controller.dart';
import 'package:kaamnow/core/push/push_controller.dart';
import 'package:kaamnow/ui/worker/job_feed_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'admin_test.dart' show paged;
import 'helpers.dart';
import 'portfolio_test.dart' show workerProfileJson;
import 'promos_test.dart' show pumpScreen;

void main() {
  group('worker job feed', () {
    late List<Object> jobs;
    Map<String, dynamic> approved() => {...workerProfileJson(), 'verification_status': 'verified'};
    Map<String, dynamic> profile = approved();

    Future<Harness> pumpFeed(WidgetTester tester) => pumpScreen(tester,
        MultiProvider(providers: [
          ChangeNotifierProvider(create: (_) => PushController(bannerDismissed: true)),
          ChangeNotifierProvider(create: (_) => InstallController(bannerDismissed: true)),
        ], child: const JobFeedScreen(refreshEvery: Duration(seconds: 20))), role: 'worker', setup: (h) {
      h.backend.on('GET /workers/me/', (_) => ok(profile));
      h.backend.on('GET /requests/', (_) => ok(paged(jobs)));
    });

    setUp(() {
      jobs = [];
      profile = approved();
    });

    testWidgets('a new worker sees what is missing, then that the registration is pending', (tester) async {
      profile = {...workerProfileJson(), 'verification_status': 'pending', 'documents_uploaded': ['cnic_front']};
      await pumpFeed(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('registration-incomplete')), findsOneWidget);
      expect(find.text('Get verified to send offers'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      profile = {...profile, 'documents_uploaded': ['cnic_back', 'cnic_front']};
      await pumpFeed(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('registration-pending')), findsOneWidget);
      expect(find.text('Registration pending'), findsOneWidget);
      expect(find.textContaining('an SMS when you are approved'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('until an admin approves the account, the worker sees no jobs and cannot go online', (tester) async {
      profile = {...workerProfileJson(), 'verification_status': 'pending', 'documents_uploaded': ['cnic_back', 'cnic_front']};
      jobs = [requestJson()];
      await pumpFeed(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('account-not-active')), findsOneWidget);
      expect(find.text('Your account is not active yet'), findsOneWidget);
      expect(find.text('Approval by a KaamNow admin'), findsOneWidget);
      expect(find.byKey(const Key('job-11')), findsNothing);
      expect(find.byKey(const Key('availability')), findsNothing);

      // The admin approves: "Check again" shows the jobs and the online switch.
      profile = approved();
      await tester.tap(find.byKey(const Key('approval-check-again')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('account-not-active')), findsNothing);
      expect(find.byKey(const Key('job-11')), findsOneWidget);
      expect(find.byKey(const Key('availability')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a rejected worker sees the reason', (tester) async {
      profile = {...workerProfileJson(), 'verification_status': 'rejected', 'rejection_reason': 'CNIC photo is blurry',
          'documents_uploaded': ['cnic_back', 'cnic_front']};
      await pumpFeed(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('registration-rejected')), findsOneWidget);
      expect(find.text('CNIC photo is blurry'), findsOneWidget);
      expect(find.byKey(const Key('approval-open-profile')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a new job shows up on its own, without reloading the page', (tester) async {
      final h = await pumpFeed(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('job-11')), findsNothing);

      jobs = [requestJson()];
      await tester.pump(const Duration(seconds: 21));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('job-11')), findsOneWidget);
      expect(h.backend.callsTo('GET /requests/').length, 2);
      expect(h.backend.callsTo('GET /requests/').last.url.queryParameters['scope'], 'feed');

      await tester.pumpWidget(const SizedBox()); // stops the timer
    });

    testWidgets('the refresh button reloads the list', (tester) async {
      await pumpFeed(tester);
      await tester.pumpAndSettle();
      jobs = [requestJson()];
      await tester.tap(find.byKey(const Key('feed-refresh')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('job-11')), findsOneWidget);
      expect(find.text('Fan not working'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });
  });
}
