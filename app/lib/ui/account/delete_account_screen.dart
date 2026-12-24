import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../legal/legal_text.dart';
import '../../models/models.dart';
import '../legal/legal_screen.dart';
import '../widgets/common.dart';
import '../widgets/language_button.dart';

/// "Delete my account". Also a public web page (/delete-account), for people who no longer have the
/// app: they read what happens, log in and delete.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});
  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  bool _busy = false;
  bool _deleted = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete(Future<void> Function() reload) async {
    final t = context.t;
    if (_password.text.isEmpty) {
      setState(() => _error = t.enterPassword);
      return;
    }
    if (!await confirm(context, t.deleteAccountConfirmTitle, t.deleteAccountCannotUndo, ok: t.deleteForever)) return;
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<Session>().deleteAccount(_password.text);
      if (mounted) setState(() => _deleted = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      // The label would only repeat "Password: The password is incorrect."
      setState(() => _error = e.fieldErrors['password'] ?? e.displayMessage);
      if (e.code == 'unfinished_business') reload(); // something changed since the page was opened
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final session = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(
          title: Text(t.deleteMyAccount), leading: const PublicBackButton(), actions: const [LanguageButton()]),
      body: PageBody(
        maxWidth: 560,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          if (_deleted)
            _done(t)
          else ...[
            Text(t.deleteAccountIntro, style: Theme.of(context).textTheme.bodyLarge),
            SectionTitle(t.deleteAccountGoes),
            _bullets([t.deleteGoes1, t.deleteGoes2, t.deleteGoes3, t.deleteGoes4]),
            SectionTitle(t.deleteAccountStays),
            _bullets([t.deleteStays1, t.deleteStays2, t.deleteStays3]),
            const SizedBox(height: 20),
            if (session.isSignedIn)
              Loader<DeleteAccountCheck>(
                load: session.api.deleteAccountCheck,
                builder: (context, check, reload) => check.canDelete ? _form(t, reload) : _blocked(t, check, reload),
              )
            else ...[
              Text(t.deleteAccountLoginFirst),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('delete-login'),
                onPressed: () => context.go(Uri(path: '/login', queryParameters: {'from': '/delete-account'}).toString()),
                child: Text(t.logIn),
              ),
              const SizedBox(height: 16),
              _contact(t, session.config),
            ],
          ],
        ]),
      ),
    );
  }

  Widget _bullets(List<String> lines) => Column(children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('•  '),
              Expanded(child: Text(line)),
            ]),
          ),
      ]);

  Widget _contact(AppLocalizations t, ClientConfig config) {
    final facts = LegalFacts(email: config.supportEmail, phone: config.supportPhone);
    return Text(t.deleteAccountHelp(ltr(facts.email), ltr(facts.phone)),
        style: Theme.of(context).textTheme.bodySmall);
  }

  Widget _blocked(AppLocalizations t, DeleteAccountCheck check, Future<void> Function() reload) => Card(
        key: const Key('delete-blocked'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.deleteAccountFinishFirst, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            _bullets(check.blockers),
            const SizedBox(height: 6),
            _contact(t, context.read<Session>().config),
            const SizedBox(height: 10),
            OutlinedButton(key: const Key('delete-check-again'), onPressed: reload, child: Text(t.checkAgain)),
          ]),
        ),
      );

  Widget _form(AppLocalizations t, Future<void> Function() reload) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        key: const Key('delete-password'),
        controller: _password,
        obscureText: true,
        decoration: InputDecoration(labelText: t.deleteAccountPassword, errorText: _error, errorMaxLines: 6),
      ),
      const SizedBox(height: 16),
      FilledButton(
        key: const Key('delete-submit'),
        style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
        onPressed: _busy ? null : () => _delete(reload),
        child: _busy
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : Text(t.deleteMyAccount),
      ),
    ]);
  }

  Widget _done(AppLocalizations t) => Column(key: const Key('delete-done'), children: [
        const SizedBox(height: 24),
        const Icon(Icons.check_circle_outline, size: 56, color: Colors.green),
        const SizedBox(height: 12),
        Text(t.deleteAccountDone, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(t.deleteAccountDoneHint, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        OutlinedButton(onPressed: () => context.go('/login'), child: Text(t.logIn)),
      ]);
}
