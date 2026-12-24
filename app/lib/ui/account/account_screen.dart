import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../core/session.dart';
import '../../core/format.dart';
import '../widgets/common.dart';
import '../widgets/install_widgets.dart';
import '../widgets/push_widgets.dart';
import '../widgets/language_button.dart';
import '../../l10n/l10n.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _editProfile(BuildContext context) async {
    final session = context.read<Session>();
    final u = session.user!;
    final name = TextEditingController(text: u.fullName);
    final email = TextEditingController(text: u.email ?? '');
    final address = TextEditingController(text: u.defaultAddress);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(context.t.editProfile),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: context.t.fullName)),
          const SizedBox(height: 12),
          TextField(controller: email, decoration: InputDecoration(labelText: context.t.email)),
          if (u.isCustomer) ...[
            const SizedBox(height: 12),
            TextField(controller: address, decoration: InputDecoration(labelText: context.t.defaultAddress)),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(context.t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(context.t.save)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await runAction(context, () async {
      await session.api.updateMe({
        'full_name': name.text.trim(),
        'email': email.text.trim().isEmpty ? null : email.text.trim(),
        if (u.isCustomer) 'default_address': address.text.trim(),
      });
      await session.refreshUser();
    }, success: context.t.profileUpdated);
  }

  Future<void> _changePassword(BuildContext context) async {
    final current = TextEditingController();
    final next = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(context.t.changePassword),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: current, obscureText: true, decoration: InputDecoration(labelText: context.t.currentPassword)),
          const SizedBox(height: 12),
          TextField(controller: next, obscureText: true, decoration: InputDecoration(labelText: context.t.newPassword)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(context.t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(context.t.change)),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await runAction(context, () => context.read<Session>().api.changePassword(current.text, next.text),
        success: context.t.passwordChangedShort);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final u = session.user;
    if (u == null) return const SizedBox();
    return Scaffold(
      appBar: AppBar(title: Text(context.t.tabAccount), actions: const [LanguageButton()]),
      body: PageBody(
        child: ListView(key: const Key('account-list'), children: [
          ListTile(
            key: const Key('account-profile'),
            leading: Avatar(name: u.fullName, url: u.avatar),
            title: Text(u.fullName),
            subtitle: Text('${ltr(u.phone)}${u.email != null ? '\n${ltr(u.email!)}' : ''}'),
            isThreeLine: u.email != null,
            trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => _editProfile(context)),
          ),
          const Divider(),
          if (u.isWorker) ...[
            ListTile(
              leading: const Icon(Icons.badge),
              title: Text(context.t.workerProfileServicesDocs),
              onTap: () => context.push('/worker/profile'),
            ),
            ListTile(
              key: const Key('account-level'),
              leading: const Icon(Icons.emoji_events_outlined),
              title: Text(context.t.myLevel),
              subtitle: Text(context.t.myLevelHint),
              onTap: () => context.push('/worker/level'),
            ),
            ListTile(
              key: const Key('account-packages'),
              leading: const Icon(Icons.sell_outlined),
              title: Text(context.t.myPackages),
              subtitle: Text(context.t.myPackagesHint),
              onTap: () => context.push('/worker/packages'),
            ),
            ListTile(
              key: const Key('account-tips'),
              leading: const Icon(Icons.volunteer_activism_outlined),
              title: Text(context.t.myTips),
              subtitle: Text(context.t.myTipsHint),
              onTap: () => context.push('/worker/tips'),
            ),
            ListTile(
              key: const Key('account-reviews'),
              leading: const Icon(Icons.rate_review_outlined),
              title: Text(context.t.myReviews),
              subtitle: Text(context.t.myReviewsHint),
              onTap: () => context.push('/worker/reviews'),
            ),
            ListTile(
              key: const Key('account-portfolio'),
              leading: const Icon(Icons.photo_library),
              title: Text(context.t.myPortfolio),
              subtitle: Text(context.t.myPortfolioHint),
              onTap: () => context.push('/worker/portfolio'),
            ),
            ListTile(
              key: const Key('account-schedule'),
              leading: const Icon(Icons.event_available),
              title: Text(context.t.myScheduleTitle),
              subtitle: Text(context.t.myScheduleSubtitle),
              onTap: () => context.push('/worker/schedule'),
            ),
            ListTile(leading: const Icon(Icons.payments), title: Text(context.t.earnings), onTap: () => context.push('/worker/earnings')),
            if (session.config.paidWorkerPlans)
              ListTile(leading: const Icon(Icons.workspace_premium), title: Text(context.t.plans), onTap: () => context.push('/worker/plans')),
          ],
          if (u.isCustomer)
            ListTile(
              key: const Key('account-my-workers'),
              leading: const Icon(Icons.favorite_border),
              title: Text(context.t.myWorkers),
              onTap: () => context.push('/my-workers'),
            ),
          if (u.isCustomer)
            ListTile(
              key: const Key('account-addresses'),
              leading: const Icon(Icons.bookmark_border),
              title: Text(context.t.savedAddresses),
              subtitle: Text(context.t.savedAddressesHint),
              onTap: () => context.push('/addresses'),
            ),
          if (u.isCustomer)
            ListTile(
              key: const Key('account-membership'),
              leading: Icon(Icons.workspace_premium, color: Colors.amber.shade800),
              title: Text(context.t.membership),
              subtitle: Text(context.t.membershipHint),
              onTap: () => context.push('/membership'),
            ),
          if (u.isCustomer)
            ListTile(
              key: const Key('account-business'),
              leading: const Icon(Icons.business),
              title: Text(context.t.businessAccount),
              subtitle: Text(context.t.businessAccountHint),
              onTap: () => context.push('/business'),
            ),
          ListTile(
            key: const Key('account-safety'),
            leading: const Icon(Icons.contact_phone),
            title: Text(context.t.emergencyContacts),
            subtitle: Text(context.t.emergencyContactsHint),
            onTap: () => context.push('/safety/contacts'),
          ),
          ListTile(
            key: const Key('account-recurring'),
            leading: const Icon(Icons.repeat),
            title: Text(context.t.repeatingJobs),
            subtitle: Text(u.isWorker ? context.t.repeatingJobsWorkerHint : context.t.repeatingJobsCustomerHint),
            onTap: () => context.push('/recurring'),
          ),
          ListTile(
            key: const Key('account-invite'),
            leading: const Icon(Icons.card_giftcard),
            title: Text(context.t.inviteFriends),
            onTap: () => context.push('/invite'),
          ),
          if (!u.isAdmin)
            SwitchListTile(
              key: const Key('reminders-switch'),
              secondary: const Icon(Icons.alarm),
              title: Text(context.t.bookingRemindersSetting),
              subtitle: Text(context.t.bookingRemindersHint),
              value: u.bookingReminders,
              onChanged: (on) async {
                final updated = await runAction(context, () => session.api.updateMe({'booking_reminders': on}));
                if (updated != null) session.setUser(updated);
              },
            ),
          const PushTile(),
          const InstallTile(),
          if (!u.isAdmin)
            ListTile(
              key: const Key('account-support-chat'),
              leading: const Icon(Icons.chat_outlined),
              title: Text(context.t.supportChat),
              subtitle: Text(context.t.supportChatHint),
              onTap: () => context.push('/support'),
            ),
          ListTile(leading: const Icon(Icons.support_agent), title: Text(context.t.helpAndComplaints), onTap: () => context.push('/complaints')),
          ListTile(leading: const Icon(Icons.lock), title: Text(context.t.changePassword), onTap: () => _changePassword(context)),
          ListTile(
            key: const Key('logout'),
            leading: const Icon(Icons.logout),
            title: Text(context.t.logOut),
            onTap: () => session.logout(),
          ),
          const Divider(),
          ListTile(
            key: const Key('account-privacy'),
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(context.t.privacyPolicy),
            onTap: () => context.push('/privacy'),
          ),
          ListTile(
            key: const Key('account-terms'),
            leading: const Icon(Icons.description_outlined),
            title: Text(context.t.termsOfUse),
            onTap: () => context.push('/terms'),
          ),
          if (!u.isAdmin)
            ListTile(
              key: const Key('account-delete'),
              leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
              title: Text(context.t.deleteMyAccount, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () => context.push('/delete-account'),
            ),
          if (session.config.supportEmail.isNotEmpty)
            ListTile(dense: true, leading: const Icon(Icons.mail_outline), title: Text(context.t.supportEmail(session.config.supportEmail))),
          if (session.config.supportPhone.isNotEmpty)
            ListTile(dense: true, leading: const Icon(Icons.phone_outlined), title: Text(ltr(session.config.supportPhone))),
          ListTile(dense: true, title: Text(context.t.appVersion(AppConfig.appVersion))),
        ]),
      ),
    );
  }
}
