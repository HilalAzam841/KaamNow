import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../legal/legal_screen.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/language_button.dart';

/// The About tab: how KaamNow works (for customers and for workers), why it is safe,
/// common questions, and ways to get help.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  bool? _workerView;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final session = context.watch<Session>();
    final isWorker = session.user?.isWorker == true;
    final worker = _workerView ?? isWorker;
    final steps = worker
        ? [t.aboutWorkerStep1, t.aboutWorkerStep2, t.aboutWorkerStep3]
        : [t.aboutCustomerStep1, t.aboutCustomerStep2, t.aboutCustomerStep3];
    final tags = worker
        ? [t.aboutWorkerTag1, t.aboutWorkerTag2, t.aboutWorkerTag3]
        : [t.aboutCustomerTag1, t.aboutCustomerTag2, t.aboutCustomerTag3];
    final icons = worker
        ? [Icons.toggle_on_outlined, Icons.local_offer_outlined, Icons.payments_outlined]
        : [Icons.edit_note_rounded, Icons.compare_arrows_rounded, Icons.handshake_outlined];
    final muted = theme.colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(title: Text(t.aboutTitle), automaticallyImplyLeading: false, actions: const [LanguageButton()]),
      floatingActionButton: SupportBubble(tooltip: t.supportChat, onPressed: () => context.push('/support')),
      body: PageBody(
        child: ListView(key: const Key('about-list'), padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
          HeroHeading(
            title: t.aboutHeroTitle,
            highlight: t.aboutHeroHighlight,
            subtitle: t.aboutTagline,
          ),
          Center(
            child: SegmentedButton<bool>(
              key: const Key('about-audience'),
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: theme.colorScheme.primary,
                selectedForegroundColor: theme.colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              ),
              segments: [
                ButtonSegment(value: false, icon: const Icon(Icons.home_work_outlined), label: Text(t.aboutForCustomers)),
                ButtonSegment(value: true, icon: const Icon(Icons.engineering_outlined), label: Text(t.aboutForWorkers)),
              ],
              selected: {worker},
              onSelectionChanged: (v) => setState(() => _workerView = v.first),
            ),
          ),
          const SizedBox(height: 28),
          Row(children: [
            Icon(Icons.checklist_rounded, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(t.aboutStepsTitle, style: theme.textTheme.titleLarge)),
          ]),
          const SizedBox(height: 4),
          Text(t.aboutStepsSubtitle, style: TextStyle(color: muted)),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++) _StepCard(number: i + 1, tag: tags[i], icon: icons[i], text: steps[i]),
          const SizedBox(height: 28),
          HeroHeading(title: t.trustTitle, subtitle: t.trustSubtitle),
          LayoutBuilder(builder: (context, c) {
            final cards = [
              _FeatureCard(icon: Icons.verified_user_outlined, title: t.trustVerifiedTitle, body: t.trustVerifiedBody),
              _FeatureCard(icon: Icons.lock_outline_rounded, title: t.aboutSafetyTitle, body: t.aboutSafetyBody),
              _FeatureCard(icon: Icons.sell_outlined, title: t.trustPriceTitle, body: t.trustPriceBody),
              _FeatureCard(icon: Icons.location_on_outlined, title: t.trustTrackTitle, body: t.trustTrackBody),
            ];
            if (c.maxWidth < 640) return Column(children: cards);
            return Column(children: [
              for (var i = 0; i < cards.length; i += 2)
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(child: cards[i]),
                    const SizedBox(width: 12),
                    Expanded(child: cards[i + 1]),
                  ]),
                ),
            ]);
          }),
          const SizedBox(height: 20),
          HeroHeading(title: t.faqTitle, subtitle: t.faqSubtitle),
          for (final (q, a) in [
            (t.faqPayQ, t.faqPayA),
            (t.faqJoinQ, t.faqJoinA(session.config.commissionPercent)),
            (t.faqCancelQ, t.faqCancelA),
            (t.faqHelpQ, t.faqHelpA),
          ])
            _FaqItem(question: q, answer: a),
          const SizedBox(height: 24),
          _HelpCard(worker: isWorker),
          const SizedBox(height: 20),
          const LegalLinks(),
          Center(child: Text('${t.appName} ${AppConfig.appVersion}', style: theme.textTheme.bodySmall)),
          const SizedBox(height: 56),
        ]),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.tag, required this.icon, required this.text});
  final int number;
  final String tag;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outlineVariant),
                color: theme.colorScheme.surfaceContainerHigh,
              ),
              child: Text(number.toString().padLeft(2, '0'),
                  style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Align(alignment: AlignmentDirectional.centerEnd, child: Pill(tag.toUpperCase()))),
          ]),
          const SizedBox(height: 18),
          IconTile(icon),
          const SizedBox(height: 14),
          Text(text, style: theme.textTheme.titleMedium?.copyWith(height: 1.35)),
        ]),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(icon, size: 42),
          const SizedBox(height: 14),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(body, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, height: 1.5)),
        ]),
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: theme.colorScheme.primary,
        collapsedIconColor: theme.colorScheme.onSurfaceVariant,
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(question, style: theme.textTheme.titleSmall),
        children: [
          Divider(color: theme.colorScheme.outlineVariant),
          const SizedBox(height: 8),
          Text(answer, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, height: 1.5)),
        ],
      ),
    );
  }
}

/// The closing card: a call to action, and the support chat and report buttons.
class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.worker});
  final bool worker;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Pill(t.onlineNow, gold: true, icon: Icons.circle),
          const SizedBox(height: 14),
          Text(worker ? t.ctaWorkerTitle : t.ctaReadyTitle, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(worker ? t.ctaWorkerBody : t.ctaReadyBody, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('about-cta'),
              onPressed: () => context.go(worker ? '/jobs' : '/requests/new'),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(worker ? t.tabJobs : t.postAJob),
            ),
          ),
          const SizedBox(height: 24),
          Divider(color: theme.colorScheme.outlineVariant),
          const SizedBox(height: 12),
          Text(t.aboutHelpTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(t.aboutHelpBody, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            ElevatedButton.icon(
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
        ]),
      ),
    );
  }
}
