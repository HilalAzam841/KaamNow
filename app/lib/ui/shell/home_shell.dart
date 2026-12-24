import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/booking_socket.dart';
import '../../core/live_events.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../account/notifications_screen.dart' show notificationTarget;
import '../../l10n/l10n.dart';
import '../theme.dart';
import 'profile_menu.dart';

class NavItem {
  const NavItem(this.path, this.label, this.icon, {this.key});
  final String path;
  final String label;
  final IconData icon;
  final String? key;
}

/// The main tabs: the bottom bar on phones, the top of the side menu on wide screens.
List<NavItem> customerTabs(AppLocalizations t) => [
      NavItem('/', t.tabHome, Icons.home_rounded, key: 'home'),
      NavItem('/requests', t.tabMyRequests, Icons.assignment_rounded, key: 'requests'),
      NavItem('/bookings', t.tabBookings, Icons.event_available_rounded, key: 'bookings'),
      NavItem('/about', t.tabAbout, Icons.info_outline_rounded, key: 'about'),
      NavItem('/account', t.tabAccount, Icons.person_rounded, key: 'account'),
    ];

List<NavItem> workerTabs(AppLocalizations t) => [
      NavItem('/jobs', t.tabJobs, Icons.work_rounded, key: 'jobs'),
      NavItem('/offers', t.tabMyOffers, Icons.local_offer_rounded, key: 'offers'),
      NavItem('/bookings', t.tabBookings, Icons.event_available_rounded, key: 'bookings'),
      NavItem('/about', t.tabAbout, Icons.info_outline_rounded, key: 'about'),
      NavItem('/account', t.tabAccount, Icons.person_rounded, key: 'account'),
    ];

/// Extra links in the side menu on wide screens (on phones they are in Account).
List<NavItem> customerShortcuts(AppLocalizations t) => [
      NavItem('/notifications', t.tabAlerts, Icons.notifications_rounded),
      NavItem('/my-workers', t.myWorkers, Icons.favorite_border),
      NavItem('/addresses', t.savedAddresses, Icons.bookmark_border),
      NavItem('/recurring', t.repeatingJobs, Icons.repeat),
      NavItem('/membership', t.membership, Icons.workspace_premium_outlined),
      NavItem('/support', t.supportChat, Icons.forum_outlined),
      NavItem('/complaints', t.helpAndComplaints, Icons.support_agent),
    ];

List<NavItem> workerShortcuts(AppLocalizations t) => [
      NavItem('/notifications', t.tabAlerts, Icons.notifications_rounded),
      NavItem('/worker/earnings', t.earnings, Icons.payments_outlined),
      NavItem('/worker/schedule', t.myScheduleTitle, Icons.schedule),
      NavItem('/worker/level', t.myLevel, Icons.emoji_events_outlined),
      NavItem('/worker/portfolio', t.myPortfolio, Icons.photo_library_outlined),
      NavItem('/recurring', t.repeatingJobs, Icons.repeat),
      NavItem('/support', t.supportChat, Icons.forum_outlined),
      NavItem('/complaints', t.helpAndComplaints, Icons.support_agent),
    ];

bool _matches(String location, String path) =>
    path == '/' ? location == '/' : (location == path || location.startsWith('$path/'));

/// Which of [items] the page at [location] belongs to (the longest matching path), or -1.
int matchNav(String location, List<NavItem> items) {
  var best = -1;
  var bestLength = -1;
  for (var i = 0; i < items.length; i++) {
    final p = items[i].path;
    if (_matches(location, p) && p.length > bestLength) {
      best = i;
      bestLength = p.length;
    }
  }
  return best;
}

/// The tab to highlight on phones. Pages that are not a tab of their own belong to Home
/// (worker pages and packages a customer browses) or to Account (settings and the rest).
int tabIndexFor(String location, List<NavItem> tabs) {
  final i = matchNav(location, tabs);
  if (i >= 0) return i;
  const homePages = ['/packages', '/workers'];
  if (homePages.any((p) => _matches(location, p))) return 0;
  return tabs.length - 1;
}

/// The app layout for customers and workers, on every page after signing in:
/// - wide screens (website): a side menu with the tabs and shortcuts, and a top bar;
/// - phones: a top bar and tabs at the bottom.
/// The top bar always shows the alerts bell and the user's photo and name.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  static const wideBreakpoint = 900.0;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _unread = 0;

  /// Counts asked for before the alerts were seen are out of date and ignored.
  int _pollId = 0;
  Timer? _timer;
  late final BookingSocket _live = BookingSocket.me(tokens: context.read<Session>().tokens, connector: liveSocketConnector);
  StreamSubscription<SocketEvent>? _liveSub;

  @override
  void initState() {
    super.initState();
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _poll());
    // New notifications arrive here at once (offer accepted, new job, message...), even without
    // Firebase push: show them, update the bell and let open lists reload.
    _liveSub = _live.events.listen(_onLive);
    _live.connect();
    alertsSeen.addListener(_onSeen);
  }

  void _onSeen() {
    if (!mounted) return;
    _pollId++;
    setState(() => _unread = 0);
  }

  /// Opening an alert from the pop-up counts as seeing it.
  Future<void> _openAlert(AppNotification n, String target) async {
    final api = context.read<Session>().api;
    context.push(target);
    try {
      await api.markNotificationRead(n.id);
    } catch (_) {}
    if (mounted) _poll();
  }

  void _onLive(SocketEvent e) {
    if (!mounted) return;
    if (e.type == 'socket.open') {
      // Back online: catch up on anything missed while disconnected.
      _poll();
      liveRefresh.value++;
      return;
    }
    if (e.type == 'refresh') {
      // A job or offer changed (posted, offered, countered, booked, cancelled...): reload open lists
      // quietly. Changes that matter to the user also come as a notification with an alert.
      liveRefresh.value++;
      return;
    }
    if (e.type != 'notification') return;
    final n = AppNotification.fromJson(e.data);
    setState(() => _unread++);
    liveRefresh.value++;
    final session = context.read<Session>();
    final target = notificationTarget(n,
        isWorker: session.user?.isWorker == true, isAdmin: session.user?.isAdmin == true);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      key: const Key('live-alert'),
      duration: const Duration(seconds: 8),
      persist: false, // with a button, a snack bar would otherwise stay until it is tapped
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        if (n.body.isNotEmpty) Text(n.body),
      ]),
      action: target == null ? null : SnackBarAction(label: context.t.openIt, onPressed: () => _openAlert(n, target)),
    ));
  }

  Future<void> _poll() async {
    final id = ++_pollId;
    try {
      final n = await context.read<Session>().api.unreadCount();
      if (mounted && id == _pollId) setState(() => _unread = n);
    } catch (_) {}
  }

  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location) _poll();
  }

  @override
  void dispose() {
    alertsSeen.removeListener(_onSeen);
    _timer?.cancel();
    _liveSub?.cancel();
    _live.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Session>().user;
    final t = context.t;
    final worker = user?.isWorker == true;
    final tabs = worker ? workerTabs(t) : customerTabs(t);
    final shortcuts = worker ? workerShortcuts(t) : customerShortcuts(t);
    final width = MediaQuery.sizeOf(context).width;
    final theme = Theme.of(context);

    if (width >= HomeShell.wideBreakpoint) {
      final items = [...tabs, ...shortcuts];
      final selected = matchNav(widget.location, items);
      return Scaffold(
        key: const Key('shell-wide'),
        body: Row(children: [
          SizedBox(
            width: 256,
            child: NavigationDrawer(
              key: const Key('shell-side-menu'),
              elevation: 0,
              selectedIndex: selected < 0 ? null : selected,
              onDestinationSelected: (i) => context.go(items[i].path),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
                  child: BrandMark(subtitle: user == null ? null : roleName(t, user)),
                ),
                for (final item in tabs)
                  NavigationDrawerDestination(
                    key: Key('nav-${item.key}'),
                    icon: Icon(item.icon),
                    label: Text(item.label),
                  ),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 28, vertical: 8), child: Divider()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 16, 8),
                  child: Text(t.shortcuts.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.4, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurfaceVariant)),
                ),
                for (final item in shortcuts)
                  NavigationDrawerDestination(
                    icon: item.path == '/notifications' && _unread > 0
                        ? Badge(label: Text('$_unread'), child: Icon(item.icon))
                        : Icon(item.icon),
                    label: Flexible(child: Text(item.label, overflow: TextOverflow.ellipsis)),
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(children: [
              Material(
                color: theme.colorScheme.surfaceContainerLow,
                child: SafeArea(
                  bottom: false,
                  child: SizedBox(
                    height: 68,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(children: [
                        const Spacer(),
                        const ThemeToggleButton(),
                        const SizedBox(width: 4),
                        NotificationsBell(unread: _unread),
                        const SizedBox(width: 8),
                        const ProfileMenuButton(),
                      ]),
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(child: widget.child),
            ]),
          ),
        ]),
      );
    }

    final index = tabIndexFor(widget.location, tabs);
    // The chat uses the whole screen, and the tabs step aside while typing.
    final hideTabs = widget.location.endsWith('/chat') || MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      key: const Key('shell-narrow'),
      appBar: AppBar(
        titleSpacing: 16,
        automaticallyImplyLeading: false,
        title: const BrandMark(),
        toolbarHeight: 64,
        actions: [
          const ThemeToggleButton(),
          NotificationsBell(unread: _unread),
          const ProfileMenuButton(showName: false),
          const SizedBox(width: 8),
        ],
        shape: Border(bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.4))),
      ),
      body: widget.child,
      bottomNavigationBar: hideTabs ? null : NavigationBar(
        selectedIndex: index,
        destinations: [
          for (final item in tabs)
            NavigationDestination(key: Key('nav-${item.key}'), icon: Icon(item.icon), label: item.label),
        ],
        onDestinationSelected: (i) => context.go(tabs[i].path),
      ),
    );
  }
}
