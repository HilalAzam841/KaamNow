import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/live_events.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../widgets/language_button.dart';
import '../../l10n/l10n.dart';

/// Where a notification should take the user, or null.
String? notificationTarget(AppNotification n, {required bool isWorker, bool isAdmin = false}) {
  final d = n.data;
  final booking = d['booking_id'];
  final request = d['request_id'];
  if (n.type == 'safety' && isAdmin) return '/admin/sos';
  if (booking != null) return '/bookings/$booking';
  if (request != null) return isWorker ? '/jobs/$request' : '/requests/$request';
  if (n.type == 'verification' && isWorker) return '/worker/profile';
  if (n.type == 'subscription' && isWorker) return '/worker/plans';
  if (n.type == 'complaint') return '/complaints';
  if (d['recurring_id'] != null) return '/recurring';
  return null;
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final key = GlobalKey<LoaderState<Paged<AppNotification>>>();

  void _onLive() => key.currentState?.reload();

  @override
  void initState() {
    super.initState();
    liveRefresh.addListener(_onLive);
  }

  @override
  void dispose() {
    liveRefresh.removeListener(_onLive);
    super.dispose();
  }

  /// Showing the list is seeing the alerts: the bell drops its number. The new ones stay
  /// highlighted in the list until it is loaded again.
  Future<Paged<AppNotification>> _load() async {
    final api = context.read<Session>().api;
    final page = await api.notifications();
    if (page.results.any((n) => !n.isRead) || page.hasMore) {
      api.markAllNotificationsRead().then((_) {
        alertsSeen.value++;
      }, onError: (_) {});
    }
    return page;
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    final isWorker = session.user?.isWorker == true;
    return Scaffold(
      appBar: AppBar(title: Text(context.t.tabAlerts), actions: [
        TextButton(
          onPressed: () async {
            await runAction(context, session.api.markAllNotificationsRead);
            alertsSeen.value++;
            key.currentState?.reload();
          },
          child: Text(context.t.markAllRead),
        ),
        const LanguageButton(),
      ]),
      body: Loader<Paged<AppNotification>>(
        key: key,
        load: _load,
        builder: (context, page, reload) {
          if (page.results.isEmpty) {
            return EmptyView(icon: Icons.notifications_none, title: context.t.noAlertsYet);
          }
          return RefreshIndicator(
            onRefresh: reload,
            child: PageBody(
              child: ListView.separated(
                itemCount: page.results.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final n = page.results[i];
                  return ListTile(
                    leading: Icon(n.isRead ? Icons.notifications_none : Icons.notifications_active,
                        color: n.isRead ? null : Theme.of(context).colorScheme.primary),
                    title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold)),
                    subtitle: Text('${n.body}\n${ago(n.createdAt)}'),
                    isThreeLine: true,
                    onTap: () async {
                      if (!n.isRead) session.api.markNotificationRead(n.id).catchError((_) {});
                      final target = notificationTarget(n, isWorker: isWorker, isAdmin: session.user?.isAdmin == true);
                      if (target != null) await context.push(target);
                      reload();
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
