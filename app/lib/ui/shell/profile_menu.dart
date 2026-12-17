import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../models/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

String roleName(AppLocalizations t, User u) =>
    u.isAdmin ? t.roleAdmin : (u.isWorker ? t.roleWorker : t.roleCustomer);

/// The KaamNow logo and name ("Kaam" and a gold "Now"), with a small line under it:
/// the role in the side menu, otherwise "Instant service".
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.subtitle});
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      const KaamLogo(),
      const SizedBox(width: 10),
      Flexible(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          KaamWordmark(
              name: context.t.appName,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.1)),
          Text((subtitle ?? context.t.brandTagline).toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.2, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurfaceVariant)),
        ]),
      ),
    ]);
  }
}

/// Bell with the unread count; opens the alerts page.
class NotificationsBell extends StatelessWidget {
  const NotificationsBell({super.key, required this.unread});
  final int unread;

  @override
  Widget build(BuildContext context) => IconButton(
        key: const Key('shell-alerts'),
        tooltip: context.t.tabAlerts,
        onPressed: () => context.go('/notifications'),
        icon: unread > 0
            ? Badge(label: Text('$unread'), child: const Icon(Icons.notifications_outlined))
            : const Icon(Icons.notifications_outlined),
      );
}

enum _MenuAction { account, photo, logout }

/// The signed-in user's photo and name at the top of every page, with a small menu.
class ProfileMenuButton extends StatelessWidget {
  const ProfileMenuButton({super.key, this.showName = true, this.showAccount = true});

  /// On narrow phones only the first name is shown next to the photo.
  final bool showName;
  final bool showAccount;

  Future<void> _changePhoto(BuildContext context) async {
    final session = context.read<Session>();
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 800);
    if (picked == null || !context.mounted) return;
    final file = UploadFile(field: 'avatar', filename: picked.name, bytes: await picked.readAsBytes());
    if (!context.mounted) return;
    final user = await runAction(context, () => session.api.uploadAvatar(file), success: context.t.photoUpdated);
    if (user != null) session.setUser(user);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final u = session.user;
    if (u == null) return const SizedBox();
    final theme = Theme.of(context);
    final t = context.t;
    return PopupMenuButton<_MenuAction>(
      key: const Key('profile-menu'),
      tooltip: u.fullName,
      position: PopupMenuPosition.under,
      onSelected: (a) {
        switch (a) {
          case _MenuAction.account:
            context.go('/account');
          case _MenuAction.photo:
            _changePhoto(context);
          case _MenuAction.logout:
            session.logout();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Avatar(name: u.fullName, url: u.avatar),
            title: Text(u.fullName, style: theme.textTheme.titleSmall),
            subtitle: Text(t.signedInAs(roleName(t, u))),
          ),
        ),
        const PopupMenuDivider(),
        if (showAccount)
          PopupMenuItem(
            value: _MenuAction.account,
            child: ListTile(leading: const Icon(Icons.person_outline), title: Text(t.myAccount)),
          ),
        PopupMenuItem(
          key: const Key('profile-change-photo'),
          value: _MenuAction.photo,
          child: ListTile(leading: const Icon(Icons.photo_camera_outlined), title: Text(t.changePhoto)),
        ),
        PopupMenuItem(
          key: const Key('profile-logout'),
          value: _MenuAction.logout,
          child: ListTile(leading: const Icon(Icons.logout), title: Text(t.logOut)),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Avatar(key: const Key('shell-avatar'), name: u.fullName, url: u.avatar, radius: 17),
          if (showName) ...[
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Text(u.fullName, key: const Key('shell-user-name'), style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis),
              ),
              Text(roleName(t, u), style: theme.textTheme.labelSmall),
            ]),
          ] else ...[
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Text(u.firstName, key: const Key('shell-user-name'), style: theme.textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
          const Icon(Icons.arrow_drop_down),
        ]),
      ),
    );
  }
}
