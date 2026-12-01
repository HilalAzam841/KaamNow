import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../widgets/language_button.dart';

/// Help chat with the KaamNow team, for customers and workers.
///
/// Checks for new replies every [pollEvery] while it is open (null: only on open and after sending).
class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key, this.pollEvery = const Duration(seconds: 10)});
  final Duration? pollEvery;
  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  late final Session session = context.read<Session>();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<SupportMessage> _messages = [];
  SupportChat? _chat;
  Object? _error;
  bool _loading = true;
  bool _sending = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.pollEvery != null) _timer = Timer.periodic(widget.pollEvery!, (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    try {
      final chat = await session.api.supportChat();
      final msgs = chat == null ? <SupportMessage>[] : await session.api.supportMessages();
      if (!mounted) return;
      final grew = msgs.length != _messages.length;
      setState(() {
        _chat = chat;
        _messages = msgs;
        _loading = false;
        _error = null;
      });
      if (grew) _toBottom();
      if ((chat?.unread ?? 0) > 0) unawaited(session.api.markSupportRead().catchError((_) {}));
    } catch (e) {
      if (mounted && !quiet) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if (body.isEmpty) return;
    setState(() => _sending = true);
    final m = await runAction(context, () => session.api.sendSupportMessage(body));
    if (!mounted) return;
    setState(() => _sending = false);
    if (m != null) {
      _input.clear();
      await _load(quiet: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final chat = _chat;
    return Scaffold(
      appBar: AppBar(title: Text(t.supportChat), actions: const [LanguageButton()]),
      body: PageBody(
        child: Column(children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _messages.isEmpty
                    ? ErrorView(error: _error!, onRetry: _load)
                    : _messages.isEmpty
                        ? EmptyView(icon: Icons.support_agent, title: t.supportChatEmpty, subtitle: t.supportChatIntro)
                        : ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.all(12),
                            itemCount: _messages.length,
                            itemBuilder: (_, i) => _Bubble(message: _messages[i], mine: !_messages[i].fromStaff),
                          ),
          ),
          if (chat != null && chat.isWaiting && _messages.isNotEmpty && !_messages.last.fromStaff)
            _Note(key: const Key('support-waiting'), icon: Icons.schedule, text: t.supportChatWaiting),
          if (chat != null && chat.isClosed)
            _Note(key: const Key('support-closed'), icon: Icons.check_circle_outline, text: t.supportChatClosed,
                color: theme.colorScheme.secondaryContainer),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    key: const Key('support-input'),
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(hintText: t.typeMessage, isDense: true, counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const Key('support-send'),
                  tooltip: t.send,
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ]),
      );
}

/// A chat bubble. [mine] puts it on the viewer's side.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});
  final SupportMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        key: Key('support-msg-${message.id}'),
        constraints: const BoxConstraints(maxWidth: 480),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: mine ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (message.fromStaff)
            Text(context.t.supportTeam, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary)),
          Text(message.body),
          Align(alignment: AlignmentDirectional.centerEnd,
              child: Text(when(message.createdAt), style: theme.textTheme.labelSmall)),
        ]),
      ),
    );
  }
}
