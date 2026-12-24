import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../legal/legal_text.dart';
import '../widgets/common.dart';
import '../widgets/language_button.dart';

/// The privacy policy or the terms of use. Open to everyone, signed in or not.
class LegalScreen extends StatelessWidget {
  const LegalScreen.privacy({super.key}) : privacy = true;
  const LegalScreen.terms({super.key}) : privacy = false;
  final bool privacy;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final config = context.watch<Session>().config;
    final facts = LegalFacts(
        email: config.supportEmail, phone: config.supportPhone, commissionPercent: config.commissionPercent);
    final language = Localizations.localeOf(context).languageCode;
    final text = privacy ? privacyPolicy(language, facts) : termsOfUse(language, facts);
    return Scaffold(
      appBar: AppBar(
        title: Text(privacy ? t.privacyPolicy : t.termsOfUse),
        leading: const PublicBackButton(),
        actions: const [LanguageButton()],
      ),
      body: SelectionArea(
        child: PageBody(
          maxWidth: 720,
          child: SingleChildScrollView(
            key: const Key('legal-text'),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final line in text.trim().split('\n')) _Line(line),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Back to the last page, or home when the page was opened straight from a link.
class PublicBackButton extends StatelessWidget {
  const PublicBackButton({super.key});
  @override
  Widget build(BuildContext context) =>
      BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/'));
}

class _Line extends StatelessWidget {
  const _Line(this.line);
  final String line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Urdu (Nastaliq) already gets the taller lines it needs from the theme.
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    final style = urdu ? theme.textTheme.bodyLarge : theme.textTheme.bodyLarge?.copyWith(height: 1.5);
    if (line.startsWith('# ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Semantics(header: true, child: Text(line.substring(2), style: theme.textTheme.titleLarge)),
      );
    }
    final bullet = line.startsWith('- ');
    final body = bullet ? line.substring(2) : line;
    final bold = RegExp(r'^\*\*(.+?)\*\*').firstMatch(body);
    final text = Text.rich(
      TextSpan(children: [
        if (bold != null) TextSpan(text: bold.group(1), style: const TextStyle(fontWeight: FontWeight.w700)),
        TextSpan(text: bold == null ? body : body.substring(bold.end)),
      ]),
      style: style,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: bullet
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('•  ', style: style),
              Expanded(child: text),
            ])
          : text,
    );
  }
}

/// "Privacy policy · Terms of use", under the login form and on the About page.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});
  @override
  Widget build(BuildContext context) => Wrap(alignment: WrapAlignment.center, children: [
        TextButton(
            key: const Key('link-privacy'),
            onPressed: () => context.push('/privacy'),
            child: Text(context.t.privacyPolicy)),
        TextButton(
            key: const Key('link-terms'), onPressed: () => context.push('/terms'), child: Text(context.t.termsOfUse)),
      ]);
}
