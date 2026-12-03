import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../widgets/common.dart';
import '../widgets/language_button.dart';
import 'profile_menu.dart';

/// The About tab: what KaamNow is, how it works for this user (customer or worker), safety, help.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final worker = context.watch<Session>().user?.isWorker == true;
    final steps = worker
        ? [t.aboutWorkerStep1, t.aboutWorkerStep2, t.aboutWorkerStep3]
        : [t.aboutCustomerStep1, t.aboutCustomerStep2, t.aboutCustomerStep3];
    final icons = worker
        ? [Icons.toggle_on_outlined, Icons.local_offer_outlined, Icons.star_outline]
        : [Icons.edit_note, Icons.local_offer_outlined, Icons.handshake_outlined];

    return Scaffold(
      appBar: AppBar(title: Text(t.aboutTitle), automaticallyImplyLeading: false, actions: const [LanguageButton()]),
      body: PageBody(
        child: ListView(key: const Key('about-list'), padding: const EdgeInsets.all(16), children: [
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const BrandMark(),
                const SizedBox(height: 12),
                Text(t.aboutTagline,
                    style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Text(t.aboutHowItWorks, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          for (var i = 0; i < steps.length; i++)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Icon(icons[i])),
                title: Text('${i + 1}. ${steps[i]}'),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: Text(t.aboutSafetyTitle),
              subtitle: Text(t.aboutSafetyBody),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ListTile(
                  leading: const Icon(Icons.support_agent),
                  title: Text(t.aboutHelpTitle),
                  subtitle: Text(t.aboutHelpBody),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 72, end: 16),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.tonalIcon(
                      key: const Key('about-support-chat'),
                      onPressed: () => context.push('/support'),
                      icon: const Icon(Icons.forum_outlined),
                      label: Text(t.supportChat),
                    ),
                    OutlinedButton.icon(
                      key: const Key('about-report-problem'),
                      onPressed: () => context.push('/complaints'),
                      icon: const Icon(Icons.report_outlined),
                      label: Text(t.aboutReportProblem),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text('${t.appName} ${AppConfig.appVersion}', style: theme.textTheme.bodySmall)),
        ]),
      ),
    );
  }
}
