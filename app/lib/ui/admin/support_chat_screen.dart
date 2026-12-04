import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../models/admin_models.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import 'admin_common.dart';
import 'admin_shell.dart';

const supportChatStatuses = [('waiting', 'Waiting'), ('open', 'Open'), ('closed', 'Closed')];

/// Admin inbox of support chats from customers and workers. Waiting chats need an answer.
class AdminSupportChatsScreen extends StatefulWidget {
  const AdminSupportChatsScreen({super.key, this.refreshEvery = const Duration(seconds: 15)});
  final Duration? refreshEvery;
  @override
  State<AdminSupportChatsScreen> createState() => _AdminSupportChatsScreenState();
}

class _AdminSupportChatsScreenState extends State<AdminSupportChatsScreen> {
  String? _status = 'waiting';
  int _waiting = 0;
  final _list = GlobalKey<PagedListState<AdminSupportChat>>();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _count();
    if (widget.refreshEvery != null) {
      _timer = Timer.periodic(widget.refreshEvery!, (_) {
        _count();
        _list.currentState?.reload();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _count() async {
    try {
      final n = await adminApi(context).supportWaitingCount();
      if (mounted) setState(() => _waiting = n);
    } catch (_) {
      // The list shows any error.
    }
  }

  Future<void> _open(AdminSupportChat c) async {
    await context.push('/admin/support/${c.id}');
    if (!mounted) return;
    _count();
    _list.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) => AdminPage(
        title: 'Support chat',
        body: Column(children: [
          FilterChips(
            options: [
              for (final s in supportChatStatuses) (s.$1, s.$1 == 'waiting' && _waiting > 0 ? '${s.$2} ($_waiting)' : s.$2),
              (null, 'All'),
            ],
            selected: _status,
            onSelected: (v) {
              setState(() => _status = v);
              WidgetsBinding.instance.addPostFrameCallback((_) => _list.currentState?.reload());
            },
          ),
          Expanded(
            child: PagedList<AdminSupportChat>(
              key: _list,
              empty: _status == 'waiting' ? 'No one is waiting for an answer.' : 'No chats',
              load: (page) => adminApi(context).supportChats(status: _status, page: page),
              itemBuilder: (context, c, reload) => Card(
                child: ListTile(
                  key: Key('support-chat-${c.id}'),
                  leading: Badge(
                    isLabelVisible: c.unread > 0,
                    label: Text('${c.unread}'),
                    child: Icon(c.userRole == 'worker' ? Icons.engineering : Icons.person),
                  ),
                  title: Text('${c.userName} · ${humanize(c.userRole)}'),
                  subtitle: Text('${c.lastMessagePreview}\n${ago(c.lastMessageAt)}', maxLines: 3),
                  isThreeLine: true,
                  trailing: StatusChip(c.status, label: supportStatusLabel(c.status)),
                  onTap: () => _open(c),
                ),
              ),
            ),
          ),
        ]),
      );
}

String supportStatusLabel(String s) => switch (s) {
      'waiting' => 'Waiting',
      'open' => 'Answered',
      'closed' => 'Closed',
      _ => humanize(s),
    };

/// One support chat: the messages, a reply box, Close chat, and the person's recent jobs.
class AdminSupportChatScreen extends StatefulWidget {
  const AdminSupportChatScreen({super.key, required this.id, this.pollEvery = const Duration(seconds: 10)});
  final int id;
  final Duration? pollEvery;
  @override
  State<AdminSupportChatScreen> createState() => _AdminSupportChatScreenState();
}

class _AdminSupportChatScreenState extends State<AdminSupportChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  AdminSupportChat? _chat;
  List<SupportMessage> _messages = [];
  Object? _error;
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
      final api = adminApi(context);
      final chat = await api.supportChat(widget.id);
      final msgs = await api.supportChatMessages(widget.id);
      if (!mounted) return;
      final grew = msgs.length != _messages.length;
      setState(() {
        _chat = chat;
        _messages = msgs;
        _error = null;
      });
      if (grew) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
        });
      }
    } catch (e) {
      if (mounted && !quiet) setState(() => _error = e);
    }
  }

  Future<void> _reply() async {
    final body = _input.text.trim();
    if (body.isEmpty) return;
    setState(() => _sending = true);
    final m = await runAction(context, () => adminApi(context).replySupportChat(widget.id, body));
    if (!mounted) return;
    setState(() => _sending = false);
    if (m != null) {
      _input.clear();
      await _load(quiet: true);
    }
  }

  Future<void> _close() async {
    final ok = await confirm(context, 'Close this chat?',
        'Close it once the problem is sorted. If ${_chat?.userName ?? 'they'} write again, it opens again.',
        ok: 'Close chat');
    if (!ok || !mounted) return;
    final r = await runAction(context, () => adminApi(context).closeSupportChat(widget.id), success: 'Chat closed.');
    if (r != null) await _load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final chat = _chat;
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    if (chat == null) {
      return AdminPage(
        title: 'Support chat',
        body: _error != null ? ErrorView(error: _error!, onRetry: _load) : const Center(child: CircularProgressIndicator()),
      );
    }
    final thread = Column(children: [
      Expanded(
        child: _messages.isEmpty
            ? const Center(child: Text('No messages'))
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length,
                itemBuilder: (_, i) {
                  final m = _messages[i];
                  return Align(
                    alignment: m.fromStaff ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                    child: Container(
                      key: Key('admin-support-msg-${m.id}'),
                      constraints: const BoxConstraints(maxWidth: 480),
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: m.fromStaff ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(m.fromStaff ? 'KaamNow support' : chat.userName, style: theme.textTheme.labelMedium),
                        Text(m.body),
                        Text(when(m.createdAt), style: theme.textTheme.labelSmall),
                      ]),
                    ),
                  );
                },
              ),
      ),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            Expanded(
              child: TextField(
                key: const Key('admin-support-input'),
                controller: _input,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                decoration: const InputDecoration(hintText: 'Reply as KaamNow support', isDense: true, counterText: ''),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              key: const Key('admin-support-send'),
              tooltip: 'Send',
              onPressed: _sending ? null : _reply,
              icon: const Icon(Icons.send),
            ),
          ]),
        ),
      ),
    ]);
    final about = ListView(padding: const EdgeInsets.all(12), children: [
      Text(chat.userName, style: theme.textTheme.titleMedium),
      Text('${humanize(chat.userRole)} · ${ltr(chat.userPhone)}'),
      const SizedBox(height: 4),
      Row(children: [StatusChip(chat.status, label: supportStatusLabel(chat.status))]),
      const SizedBox(height: 16),
      Text('Recent jobs', style: theme.textTheme.titleSmall),
      if (chat.recentJobs.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('No jobs yet')),
      for (final j in chat.recentJobs)
        ListTile(
          key: Key('support-job-${j.id}'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text('#${j.id} ${j.title}'),
          subtitle: Text('${j.category} · ${rs(j.price)} · ${day(j.createdAt)}\n'
              'Customer: ${j.customerName} · Worker: ${j.workerName}'),
          isThreeLine: true,
          trailing: StatusChip(j.status),
        ),
    ]);
    return AdminPage(
      title: 'Support chat: ${chat.userName}',
      actions: [
        TextButton.icon(
          key: const Key('support-back'),
          onPressed: () => context.canPop() ? context.pop() : context.go('/admin/support'),
          icon: const Icon(Icons.arrow_back),
          label: const Text('All chats'),
        ),
        const SizedBox(width: 8),
        if (chat.status != 'closed')
          FilledButton.tonalIcon(
            key: const Key('support-close'),
            onPressed: _close,
            icon: const Icon(Icons.check),
            label: const Text('Close chat'),
          ),
      ],
      body: wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 3, child: thread),
              const VerticalDivider(width: 1),
              SizedBox(width: 340, child: about),
            ])
          : Column(children: [
              SizedBox(height: 180, child: about),
              const Divider(height: 1),
              Expanded(child: thread),
            ]),
    );
  }
}
