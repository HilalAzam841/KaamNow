import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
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
  }

  @override
  void dispose() {
    _timer?.cancel();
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
          return RefreshIndicator(
            onRefresh: reload,
            child: PageBody(
              child: ListView(padding: const EdgeInsets.all(12), children: [
                const PushBanner(),
                const InstallBanner(),
                _ReadinessBanner(profile: profile, onChanged: reload),
                if (page.results.isEmpty)
                  EmptyView(
                    icon: Icons.work_outline,
                    title: context.t.noOpenJobs,
                    subtitle: profile.isVerified && profile.isAvailable
                        ? context.t.noOpenJobsHint
                        : null,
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

class _ReadinessBanner extends StatelessWidget {
  const _ReadinessBanner({required this.profile, required this.onChanged});
  final WorkerProfile profile;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!profile.isVerified && profile.verificationStatus != 'rejected' && profile.skillTestsMissing.isNotEmpty) {
      return Card(
        key: const Key('skill-test-needed'),
        color: theme.colorScheme.tertiaryContainer,
        child: ListTile(
          leading: const Icon(Icons.quiz_outlined),
          title: Text(context.t.takeSkillTest),
          subtitle: Text(context.t.takeSkillTestHint(profile.skillTestsMissing.join(', '))),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await context.push('/worker/skill-tests');
            onChanged();
          },
        ),
      );
    }
    if (!profile.isVerified) {
      final rejected = profile.verificationStatus == 'rejected';
      // Registration sent (both CNIC sides in): waiting for an admin.
      final waiting = !rejected &&
          profile.documentsUploaded.contains('cnic_front') &&
          profile.documentsUploaded.contains('cnic_back');
      return Card(
        key: Key(rejected ? 'registration-rejected' : waiting ? 'registration-pending' : 'registration-incomplete'),
        color: rejected ? theme.colorScheme.errorContainer : theme.colorScheme.tertiaryContainer,
        child: ListTile(
          leading: Icon(rejected ? Icons.error : waiting ? Icons.hourglass_top : Icons.verified_user_outlined),
          title: Text(rejected ? context.t.verificationRejected : waiting ? context.t.registrationPending : context.t.getVerified),
          subtitle: Text(rejected
              ? (profile.rejectionReason.isEmpty ? context.t.updateDocsTryAgain : profile.rejectionReason)
              : waiting ? context.t.registrationPendingHint : context.t.getVerifiedHint),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await context.push('/worker/profile');
            onChanged();
          },
        ),
      );
    }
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
