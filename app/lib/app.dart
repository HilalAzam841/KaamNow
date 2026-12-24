import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/format.dart';
import 'core/install/install_controller.dart';
import 'core/locale_controller.dart';
import 'core/push/push_controller.dart';
import 'core/push/push_platform.dart';
import 'core/session.dart';
import 'l10n/l10n.dart';
import 'ui/worker/level_screen.dart';
import 'ui/worker/packages_screen.dart';
import 'ui/worker/tips_screen.dart';
import 'ui/worker/my_reviews_screen.dart';
import 'ui/customer/packages_screen.dart';
import 'ui/customer/book_package_screen.dart';
import 'ui/admin/packages_screen.dart';
import 'ui/admin/cancellation_fees_screen.dart';
import 'ui/admin/tips_screen.dart';
import 'ui/admin/guarantee_screen.dart';
import 'ui/admin/reviews_screen.dart';
import 'ui/payments/receipt_screen.dart';
import 'ui/customer/addresses_screen.dart';
import 'ui/account/account_screen.dart';
import 'ui/admin/admin_shell.dart';
import 'ui/admin/audit_screen.dart';
import 'ui/admin/complaints_screen.dart' as admin;
import 'ui/admin/jobs_screen.dart';
import 'ui/admin/overview_screen.dart';
import 'ui/admin/payments_screen.dart';
import 'ui/admin/promo_codes_screen.dart';
import 'ui/admin/payouts_screen.dart';
import 'ui/admin/plans_screen.dart';
import 'ui/admin/businesses_screen.dart';
import 'ui/admin/membership_screen.dart';
import 'ui/admin/cities_screen.dart';
import 'ui/admin/skill_questions_screen.dart';
import 'ui/admin/revenue_screen.dart';
import 'ui/admin/settings_screen.dart';
import 'ui/admin/users_screen.dart';
import 'ui/admin/workers_screen.dart';
import 'ui/account/business_screen.dart';
import 'ui/account/complaints_screen.dart';
import 'ui/account/delete_account_screen.dart';
import 'ui/legal/legal_screen.dart';
import 'ui/account/membership_screen.dart';
import 'ui/account/support_chat_screen.dart';
import 'ui/admin/support_chat_screen.dart';
import 'ui/account/notifications_screen.dart';
import 'ui/auth/login_screen.dart';
import 'ui/auth/register_screen.dart';
import 'ui/auth/forgot_password_screen.dart';
import 'ui/auth/reset_password_screen.dart';
import 'ui/auth/verify_phone_screen.dart';
import 'ui/bookings/booking_detail_screen.dart';
import 'ui/bookings/bookings_screen.dart';
import 'ui/bookings/chat_screen.dart';
import 'ui/customer/home_screen.dart';
import 'ui/customer/my_requests_screen.dart';
import 'ui/customer/new_request_screen.dart';
import 'ui/customer/request_detail_screen.dart';
import 'ui/customer/worker_public_screen.dart';
import 'ui/account/invite_screen.dart';
import 'ui/worker/schedule_screen.dart';
import 'ui/admin/no_shows_screen.dart';
import 'ui/customer/my_workers_screen.dart';
import 'ui/recurring/recurring_screen.dart';
import 'ui/safety/safety.dart';
import 'ui/admin/sos_screen.dart';
import 'ui/admin/portfolio_screen.dart';
import 'ui/worker/portfolio_screen.dart';
import 'ui/shell/about_screen.dart';
import 'ui/shell/home_shell.dart';
import 'ui/theme.dart';
import 'ui/worker/earnings_report_screen.dart';
import 'ui/worker/earnings_screen.dart';
import 'ui/worker/skill_tests_screen.dart';
import 'ui/worker/job_detail_screen.dart';
import 'ui/worker/job_feed_screen.dart';
import 'ui/worker/my_offers_screen.dart';
import 'ui/worker/plans_screen.dart';
import 'ui/worker/worker_profile_screen.dart';

const _authRoutes = {'/login', '/register', '/forgot-password'};

/// Work signed in or out: the link in the password-reset email, the policies, and deleting an account
/// (the app stores ask for a web page that does it).
const _publicRoutes = {'/reset-password', '/privacy', '/terms', '/delete-account'};

GoRouter buildRouter(Session session) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: session,
    redirect: (context, state) => redirectFor(session, state.uri.toString()),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const Scaffold(body: Center(child: CircularProgressIndicator()))),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, s) => RegisterScreen(referralCode: s.uri.queryParameters['ref'])),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/verify-phone', builder: (_, _) => const VerifyPhoneScreen()),
      GoRoute(
        path: '/reset-password',
        builder: (_, s) => ResetPasswordScreen(
            uid: s.uri.queryParameters['uid'] ?? '', token: s.uri.queryParameters['token'] ?? ''),
      ),
      GoRoute(path: '/privacy', builder: (_, _) => const LegalScreen.privacy()),
      GoRoute(path: '/terms', builder: (_, _) => const LegalScreen.terms()),
      GoRoute(path: '/delete-account', builder: (_, _) => const DeleteAccountScreen()),
      ShellRoute(
        builder: (context, state, child) => AdminShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/admin', builder: (_, _) => const AdminOverviewScreen()),
          GoRoute(path: '/admin/workers', builder: (_, _) => const AdminWorkersScreen()),
          GoRoute(
            path: '/admin/workers/:id',
            builder: (_, s) => AdminWorkerReviewScreen(id: int.parse(s.pathParameters['id']!)),
          ),
          GoRoute(path: '/admin/users', builder: (_, _) => const AdminUsersScreen()),
          GoRoute(path: '/admin/bookings', builder: (_, _) => const AdminJobsScreen()),
          GoRoute(path: '/admin/revenue', builder: (_, _) => const AdminRevenueScreen()),
          GoRoute(path: '/admin/payments', builder: (_, _) => const AdminPaymentsScreen()),
          GoRoute(path: '/admin/promo-codes', builder: (_, _) => const AdminPromoCodesScreen()),
          GoRoute(path: '/admin/payouts', builder: (_, _) => const AdminPayoutsScreen()),
          GoRoute(path: '/admin/plans', builder: (_, _) => const AdminPlansScreen()),
          GoRoute(path: '/admin/cities', builder: (_, _) => const AdminCitiesScreen()),
          GoRoute(path: '/admin/membership', builder: (_, _) => const AdminMembershipScreen()),
          GoRoute(path: '/admin/businesses', builder: (_, _) => const AdminBusinessesScreen()),
          GoRoute(path: '/admin/skill-questions', builder: (_, _) => const AdminSkillQuestionsScreen()),
          GoRoute(path: '/admin/support', builder: (_, _) => const AdminSupportChatsScreen()),
          GoRoute(
            path: '/admin/support/:id',
            builder: (_, s) => AdminSupportChatScreen(id: int.parse(s.pathParameters['id']!)),
          ),
          GoRoute(path: '/admin/complaints', builder: (_, _) => const admin.AdminComplaintsScreen()),
          GoRoute(path: '/admin/no-shows', builder: (_, _) => const AdminNoShowsScreen()),
          GoRoute(path: '/admin/sos', builder: (_, _) => const AdminSosScreen()),
          GoRoute(path: '/admin/portfolio', builder: (_, _) => const AdminPortfolioScreen()),
          GoRoute(path: '/admin/packages', builder: (_, _) => const AdminPackagesScreen()),
          GoRoute(path: '/admin/cancellation-fees', builder: (_, _) => const AdminCancellationFeesScreen()),
          GoRoute(path: '/admin/tips', builder: (_, _) => const AdminTipsScreen()),
          GoRoute(path: '/admin/guarantee', builder: (_, _) => const AdminGuaranteeScreen()),
          GoRoute(path: '/admin/reviews', builder: (_, _) => const AdminReviewsScreen()),
          GoRoute(path: '/admin/settings', builder: (_, _) => const AdminSettingsScreen()),
          GoRoute(path: '/admin/audit', builder: (_, _) => const AdminAuditScreen()),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => HomeShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const CustomerHomeScreen()),
          GoRoute(path: '/requests', builder: (_, _) => const MyRequestsScreen()),
          GoRoute(path: '/jobs', builder: (_, _) => const JobFeedScreen()),
          GoRoute(path: '/offers', builder: (_, _) => const MyOffersScreen()),
          GoRoute(path: '/bookings', builder: (_, _) => const BookingsScreen()),
          GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
          GoRoute(path: '/account', builder: (_, _) => const AccountScreen()),
          GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
          // Every other page keeps the tabs and the top bar too.
          GoRoute(
            path: '/requests/new',
            builder: (_, s) => NewRequestScreen(
              categoryId: int.tryParse(s.uri.queryParameters['category'] ?? ''),
              workerId: int.tryParse(s.uri.queryParameters['worker'] ?? ''),
            ),
          ),
          GoRoute(path: '/requests/:id', builder: (_, s) => RequestDetailScreen(id: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/workers/:id', builder: (_, s) => WorkerPublicScreen(id: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/jobs/:id', builder: (_, s) => JobDetailScreen(id: int.parse(s.pathParameters['id']!))),
          GoRoute(
              path: '/bookings/:id',
              builder: (_, s) => BookingDetailScreen(
                  id: int.parse(s.pathParameters['id']!), askRating: s.uri.queryParameters['rate'] == '1')),
          GoRoute(path: '/bookings/:id/chat', builder: (_, s) => ChatScreen(bookingId: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/worker/profile', builder: (_, _) => const WorkerProfileScreen()),
          GoRoute(path: '/worker/skill-tests', builder: (_, _) => const SkillTestsScreen()),
          GoRoute(path: '/invite', builder: (_, _) => const InviteScreen()),
          GoRoute(path: '/worker/schedule', builder: (_, _) => const ScheduleScreen()),
          GoRoute(path: '/worker/portfolio', builder: (_, _) => const PortfolioScreen()),
          GoRoute(path: '/my-workers', builder: (_, _) => const MyWorkersScreen()),
          GoRoute(path: '/recurring', builder: (_, _) => const RecurringJobsScreen()),
          GoRoute(path: '/addresses', builder: (_, _) => const AddressesScreen()),
          GoRoute(path: '/business', builder: (_, _) => const BusinessScreen()),
          GoRoute(path: '/membership', builder: (_, _) => const MembershipScreen()),
          GoRoute(path: '/support', builder: (_, _) => const SupportChatScreen()),
          GoRoute(path: '/safety/contacts', builder: (_, _) => const EmergencyContactsScreen()),
          GoRoute(
              path: '/payments/:id/receipt',
              builder: (_, s) => ReceiptScreen(paymentId: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/worker/level', builder: (_, _) => const LevelScreen()),
          GoRoute(path: '/worker/packages', builder: (_, _) => const MyPackagesScreen()),
          GoRoute(path: '/worker/tips', builder: (_, _) => const TipsScreen()),
          GoRoute(path: '/worker/reviews', builder: (_, _) => const MyReviewsScreen()),
          GoRoute(
            path: '/packages',
            builder: (_, s) => PackagesScreen(categoryId: int.tryParse(s.uri.queryParameters['category'] ?? '')),
          ),
          GoRoute(
              path: '/packages/:id/book',
              builder: (_, s) => BookPackageScreen(packageId: int.parse(s.pathParameters['id']!))),
          GoRoute(path: '/worker/earnings', builder: (_, _) => const EarningsScreen()),
          GoRoute(path: '/worker/earnings/report', builder: (_, _) => const EarningsReportScreen()),
          GoRoute(path: '/worker/plans', builder: (_, _) => const PlansScreen()),
          GoRoute(path: '/complaints', builder: (_, _) => const ComplaintsScreen()),
          GoRoute(
            path: '/complaints/new',
            builder: (_, s) => NewComplaintScreen(bookingId: int.tryParse(s.uri.queryParameters['booking'] ?? '')),
          ),
        ],
      ),
      GoRoute(path: '/share/:token', builder: (_, s) => SharedJobScreen(token: s.pathParameters['token']!)),
    ],
  );
}

/// Pure routing rules, unit-tested in test/router_test.dart.
///
/// [location] is the full URI (path and query). Deep links survive the splash screen and
/// the login screen through a `from` parameter, so reloading a booking page reopens it.
String? redirectFor(Session session, String location) {
  final uri = Uri.parse(location);
  final path = uri.path.isEmpty ? '/' : uri.path;
  final isAuthRoute = _authRoutes.contains(path);
  if (_publicRoutes.contains(path) || path.startsWith('/share/')) return null;
  final from = uri.queryParameters['from'];
  // An invite link (/register?ref=...) keeps its code through the splash screen.
  final keep = !isAuthRoute || uri.queryParameters.containsKey('ref');
  String withFrom(String target) =>
      path == '/' || path == '/splash' || !keep ? target : Uri(path: target, queryParameters: {'from': location}).toString();

  switch (session.status) {
    case SessionStatus.unknown:
      return path == '/splash' ? null : withFrom('/splash');
    case SessionStatus.signedOut:
      if (isAuthRoute) return null;
      // Tapping "Log out" starts afresh: the next person to sign in lands on their own home.
      if (session.loggedOutByUser) return '/login';
      if (path == '/splash' && from != null) {
        if (_authRoutes.contains(Uri.parse(from).path)) return from;
        return Uri(path: '/login', queryParameters: {'from': from}).toString();
      }
      return withFrom('/login');
    case SessionStatus.signedIn:
      final user = session.user!;
      final home = user.isWorker ? '/jobs' : (user.isCustomer ? '/' : '/admin');
      if (session.needsPhoneVerification) return path == '/verify-phone' ? null : '/verify-phone';
      if (path == '/verify-phone') return home;
      if (isAuthRoute || path == '/splash') {
        final target = from != null && from.startsWith('/') && !from.startsWith('//') ? from : null;
        if (target != null && redirectFor(session, target) == null) return target;
        return home;
      }
      final isAdminPath = path == '/admin' || path.startsWith('/admin/');
      if (user.isAdmin) return isAdminPath ? null : '/admin';
      if (isAdminPath) return home;
      const workerOnly = ['/jobs', '/offers', '/worker'];
      const customerOnly = ['/requests'];
      if (user.isWorker && (path == '/' || customerOnly.any(path.startsWith))) return '/jobs';
      if (user.isCustomer && workerOnly.any(path.startsWith)) return '/';
      return null;
  }
}

class KaamNowApp extends StatefulWidget {
  KaamNowApp(
      {super.key,
      required this.session,
      LocaleController? locale,
      InstallController? install,
      PushController? push,
      ThemeController? theme})
      : locale = locale ?? LocaleController(),
        theme = theme ?? ThemeController(),
        install = install ?? InstallController(),
        push = push ?? PushController();
  final Session session;
  final LocaleController locale;
  final InstallController install;
  final PushController push;
  final ThemeController theme;
  @override
  State<KaamNowApp> createState() => _KaamNowAppState();
}

class _KaamNowAppState extends State<KaamNowApp> {
  late final GoRouter _router = buildRouter(widget.session);
  String? _syncedLanguage;

  @override
  void initState() {
    super.initState();
    widget.locale.addListener(_onLanguageOrSession);
    widget.session.addListener(_onLanguageOrSession);
    widget.push
      ..openRoute = _openFromNotification
      ..showForeground = _showForeground
      ..attach(widget.session);
    _onLanguageOrSession();
  }

  @override
  void dispose() {
    widget.locale.removeListener(_onLanguageOrSession);
    widget.session.removeListener(_onLanguageOrSession);
    super.dispose();
  }

  final _messenger = GlobalKey<ScaffoldMessengerState>();

  /// Tapped a notification: open its screen (the router asks signed-out users to log in first).
  void _openFromNotification(String route) => _router.go(route);

  /// The phone does not show notifications while the app is open, so show them in the app.
  void _showForeground(ForegroundAlert alert) {
    final messenger = _messenger.currentState;
    if (messenger == null) return;
    final text = [alert.title, alert.body].where((s) => s.isNotEmpty).join('\n');
    messenger.showSnackBar(SnackBar(
      key: const Key('push-foreground'),
      content: Text(text),
      duration: const Duration(seconds: 6),
      persist: false,
      action: alert.route.isEmpty
          ? null
          : SnackBarAction(label: lookupAppLocalizations(Locale(_effectiveLanguage)).openAction,
              onPressed: () => _openFromNotification(alert.route)),
    ));
  }

  /// The admin dashboard is English-only; everyone else gets the language they picked.
  String get _effectiveLanguage => widget.session.user?.isAdmin == true ? 'en' : widget.locale.code;

  /// Sends the language with every request, and saves it on the account so alerts
  /// (written by the server, also when the app is closed) use it too.
  void _onLanguageOrSession() {
    final code = _effectiveLanguage;
    widget.session.api.client.language = code;
    final user = widget.session.user;
    if (user == null || user.isAdmin) {
      _syncedLanguage = null;
      return;
    }
    if (user.language == code || _syncedLanguage == code) return;
    _syncedLanguage = code;
    widget.session.api.updateMe({'language': code}).then((_) {}, onError: (_) => _syncedLanguage = null);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.session),
        ChangeNotifierProvider.value(value: widget.locale),
        ChangeNotifierProvider.value(value: widget.install),
        ChangeNotifierProvider.value(value: widget.push),
        ChangeNotifierProvider.value(value: widget.theme),
      ],
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.locale, widget.session, widget.theme]),
        builder: (context, _) {
          final code = _effectiveLanguage;
          final urdu = code == 'ur';
          return MaterialApp.router(
            onGenerateTitle: (context) => context.t.appName,
            debugShowCheckedModeBanner: false,
            routerConfig: _router,
            scaffoldMessengerKey: _messenger,
            locale: Locale(code),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
            builder: (context, child) {
              useStrings(context.t);
              return child!;
            },
            theme: kaamTheme(Brightness.light, urdu: urdu),
            darkTheme: kaamTheme(Brightness.dark, urdu: urdu),
            themeMode: widget.theme.mode,
          );
        },
      ),
    );
  }
}
