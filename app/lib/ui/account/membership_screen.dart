import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/checkout_launcher.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../models/models.dart';
import '../widgets/common.dart';

/// The perks of a plan, one per line.
List<String> membershipPerks(BuildContext context, MembershipPlan p) {
  final t = context.t;
  return [
    if (p.hasDiscount)
      p.maxDiscountPerJob == null
          ? t.perkDiscount(p.percentLabel)
          : t.perkDiscountUpTo(p.percentLabel, rs(p.maxDiscountPerJob)),
    if (p.coversEmergencyFee) t.perkNoEmergencyFee,
    if (p.priority) t.perkPriority,
  ];
}

/// KaamNow membership: see the plans, buy or renew one, and what it has saved.
class MembershipScreen extends StatelessWidget {
  const MembershipScreen({super.key});

  Future<void> _buy(BuildContext context, MembershipPlan p, String method, Future<void> Function() reload) async {
    final api = context.read<Session>().api;
    final checkout = await runAction(context, () => api.buyMembership(p.id, method));
    if (checkout == null || !context.mounted) return;
    final outcome = await openCheckout(context, checkout);
    if (!context.mounted) return;
    showInfo(context, switch (outcome) {
      CheckoutOutcome.openedInNewTab => context.t.finishPayingNewTab,
      CheckoutOutcome.returned => context.t.membershipPaymentClosed,
      CheckoutOutcome.failed => context.t.onlinePaymentUnavailable,
    });
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final session = context.read<Session>();
    final api = session.api;
    return Scaffold(
      appBar: AppBar(title: Text(t.membership)),
      body: PageBody(
        child: Loader<(MyMembership, List<MembershipPlan>)>(
          load: () async => (await api.myMembership(), await api.membershipPlans()),
          builder: (context, data, reload) {
            final (mine, plans) = data;
            final theme = Theme.of(context);
            final active = mine.active;
            final online = session.config.paymentMethods.where((m) => m.code != 'cash' && m.available).toList();
            return RefreshIndicator(
              onRefresh: reload,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (active != null)
                    Card(
                      key: const Key('membership-active'),
                      color: theme.colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.workspace_premium, color: Colors.amber.shade800),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(t.youAreMember(active.plan.name), style: theme.textTheme.titleMedium),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(t.memberUntil(day(active.endsAt))),
                            Text(t.memberSaved(rs(mine.saved)), key: const Key('membership-saved')),
                          ],
                        ),
                      ),
                    )
                  else
                    Text(t.membershipIntro),
                  const SizedBox(height: 12),
                  for (final p in plans)
                    Card(
                      key: Key('plan-${p.id}'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(p.name, style: theme.textTheme.titleLarge)),
                                Text(t.pricePerDays(rs(p.price), p.durationDays), style: theme.textTheme.titleMedium),
                              ],
                            ),
                            if (p.description.isNotEmpty) ...[const SizedBox(height: 4), Text(p.description)],
                            const SizedBox(height: 6),
                            for (final perk in membershipPerks(context, p))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.check, size: 18, color: Colors.green),
                                    const SizedBox(width: 6),
                                    Expanded(child: Text(perk)),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 10),
                            if (active != null && active.plan.id != p.id)
                              Text(t.changePlanAfter(day(active.endsAt)), style: theme.textTheme.bodySmall)
                            else if (online.isEmpty)
                              Text(t.onlinePaymentSoon)
                            else ...[
                              if (active != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Text(t.renewAddsDays(p.durationDays), style: theme.textTheme.bodySmall),
                                ),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final m in online)
                                    FilledButton(
                                      key: Key('buy-${p.id}-${m.code}'),
                                      onPressed: () => _buy(context, p, m.code, reload),
                                      child: Text(active != null ? t.renewWith(m.label) : t.payWith(m.label)),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (plans.isEmpty) Text(t.noMembershipPlans),
                  const SizedBox(height: 8),
                  Text(t.membershipFinePrint, style: theme.textTheme.bodySmall),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
