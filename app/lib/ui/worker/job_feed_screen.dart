import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/live_events.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../widgets/install_widgets.dart';
import '../widgets/push_widgets.dart';
import '../widgets/language_button.dart';
import '../../l10n/l10n.dart';

/// Open requests near the worker that match their services. Emergencies come first.
///
/// The list refreshes itself every [refreshEvery] so a new job shows up without a page reload
/// (pull to refresh does not work with a mouse on the web), and the app bar has a refresh button.
class JobFeedScreen extends StatefulWidget {
  const JobFeedScreen({super.key, this.refreshEvery = const Duration(seconds: 20)});
  final Duration refreshEvery;

  @override
  State<JobFeedScreen> createState() => _JobFeedScreenState();
}

class _JobFeedScreenState extends State<JobFeedScreen> {
  final _loader = GlobalKey<LoaderState<(WorkerProfile, Paged<ServiceRequest>)>>();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.refreshEvery, (_) => _refresh());
    liveRefresh.addListener(_refresh);
  }

  @override
  void dispose() {
    _timer?.cancel();
    liveRefresh.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _refresh() async {
    // Only while this screen is the one on top, so a pushed job page is not reloaded underneath.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    await _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<Session>().api;
    return Scaffold(
      appBar: AppBar(title: Text(context.t.jobsNearYou), actions: [
        IconButton(
          key: const Key('feed-refresh'),
          tooltip: context.t.refreshJobs,
          icon: const Icon(Icons.refresh),
          onPressed: () => _loader.currentState?.reload(),
        ),
        const LanguageButton(),
      ]),
      body: Loader<(WorkerProfile, Paged<ServiceRequest>)>(
        key: _loader,
        load: () async => (await api.myWorkerProfile(), await api.requests(scope: 'feed')),
        builder: (context, data, reload) {
          final (profile, page) = data;
          // Until an admin approves the account, the worker sees where their registration stands
          // instead of jobs: the account is not active yet (the server sends no jobs either).
          if (!profile.isVerified) {
            return RefreshIndicator(
              onRefresh: reload,
              child: PageBody(child: _ApprovalStatus(profile: profile, onChanged: reload)),
            );
          }
          return RefreshIndicator(
            onRefresh: reload,
            child: PageBody(
              child: ListView(padding: const EdgeInsets.all(12), children: [
                const PushBanner(),
                const InstallBanner(),
                _AvailabilitySwitch(profile: profile, onChanged: reload),
                if (page.results.isEmpty)
                  EmptyView(
                    icon: Icons.work_outline,
                    title: context.t.noOpenJobs,
                    subtitle: profile.isAvailable ? context.t.noOpenJobsHint : null,
                  ),
                for (final r in page.results)
                  Card(
                    key: Key('job-${r.id}'),
                    child: ListTile(
                      leading: r.isEmergency
                          ? Tooltip(message: context.t.emergency, child: Icon(Icons.bolt, color: Colors.red))
                          : r.isDirect
                              ? Tooltip(message: context.t.askedForYou, child: const Icon(Icons.favorite, color: Colors.red))
                              : r.isPriority
                                  ? Tooltip(
                                      message: context.t.memberJob,
                                      child: Icon(Icons.workspace_premium, key: Key('member-job-${r.id}'), color: Colors.amber.shade800))
                                  : const Icon(Icons.work),
                      title: Text(r.title),
                      subtitle: Text('${r.categoryName}${r.area.isNotEmpty ? ' · ${r.area}' : ''}\n'
                          '${whenWindow(r.preferredTime, r.durationMinutes)}${r.budget != null ? ' · ${context.t.budgetLower(rs(r.budget))}' : ''}'),
                      isThreeLine: true,
                      trailing: Text(context.t.offersCount(r.offersCount)),
                      onTap: () async {
                        await context.push('/jobs/${r.id}');
                        reload();
                      },
                    ),
                  ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// Where a new worker's registration stands: send details, pass the skills test, then admin approval.
/// Shown in place of the job list until an admin approves the account.
class _ApprovalStatus extends StatelessWidget {
  const _ApprovalStatus({required this.profile, required this.onChanged});
  final WorkerProfile profile;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final rejected = profile.verificationStatus == 'rejected';
    final detailsSent = profile.documentsUploaded.contains('cnic_front') && profile.documentsUploaded.contains('cnic_back');
    final testsPassed = profile.skillTestsMissing.isEmpty;
    final needsTest = !rejected && !testsPassed;
    // Both CNIC sides in and every test passed: only the admin is left.
    final waiting = !rejected && detailsSent && testsPassed;

    final (key, icon, color, title, message) = rejected
        ? ('registration-rejected', Icons.error_outline, theme.colorScheme.error, t.verificationRejected,
            profile.rejectionReason.isEmpty ? t.updateDocsTryAgain : profile.rejectionReason)
        : waiting
            ? ('registration-pending', Icons.hourglass_top_rounded, theme.colorScheme.primary, t.registrationPending,
                t.registrationPendingHint)
            : needsTest && detailsSent
                ? ('skill-test-needed', Icons.quiz_outlined, theme.colorScheme.tertiary, t.takeSkillTest,
                    t.takeSkillTestHint(profile.skillTestsMissing.join(', ')))
                : ('registration-incomplete', Icons.verified_user_outlined, theme.colorScheme.tertiary, t.getVerified,
                    t.getVerifiedHint);

    Future<void> open(String path) async {
      await context.push(path);
      onChanged();
    }

    Widget step(bool done, String label, {bool current = false}) => ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            done ? Icons.check_circle : current ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            color: done ? Colors.green : current ? theme.colorScheme.primary : theme.disabledColor,
          ),
          title: Text(label, style: current ? const TextStyle(fontWeight: FontWeight.w600) : null),
        );

    return ListView(padding: const EdgeInsets.all(20), children: [
      Card(
        key: Key(key),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Icon(icon, size: 56, color: color)),
            const SizedBox(height: 12),
            Center(
              child: Text(t.accountNotActiveYet,
                  key: const Key('account-not-active'), style: theme.textTheme.labelLarge, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 4),
            Center(child: Text(title, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            const Divider(),
            step(detailsSent, t.approvalStepDetails, current: !detailsSent || rejected),
            step(detailsSent && testsPassed, t.approvalStepTest, current: detailsSent && !testsPassed && !rejected),
            step(false, t.approvalStepAdmin, current: waiting),
            const SizedBox(height: 8),
            Text(t.jobsAfterApproval, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            Wrap(spacing: 12, runSpacing: 8, alignment: WrapAlignment.center, children: [
              if (needsTest && detailsSent)
                FilledButton.icon(
                  key: const Key('approval-take-test'),
                  onPressed: () => open('/worker/skill-tests'),
                  icon: const Icon(Icons.quiz_outlined),
                  label: Text(t.takeSkillTest),
                )
              else if (!waiting)
                FilledButton.icon(
                  key: const Key('approval-open-profile'),
                  onPressed: () => open('/worker/profile'),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(t.editProfile),
                ),
              OutlinedButton.icon(
                key: const Key('approval-check-again'),
                onPressed: onChanged,
                icon: const Icon(Icons.refresh),
                label: Text(t.checkAgain),
              ),
            ]),
          ]),
        ),
      ),
    ]);
  }
}

class _AvailabilitySwitch extends StatelessWidget {
  const _AvailabilitySwitch({required this.profile, required this.onChanged});
  final WorkerProfile profile;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SwitchListTile(
        key: const Key('availability'),
        value: profile.isAvailable,
        title: Text(profile.isAvailable ? context.t.youAreAvailable : context.t.youAreOffline),
        subtitle: Text(context.t.onlyAvailableGetAlerts),
        onChanged: (v) async {
          await runAction(context, () => context.read<Session>().api.setAvailability(v));
          onChanged();
        },
      ),
    );
  }
}
