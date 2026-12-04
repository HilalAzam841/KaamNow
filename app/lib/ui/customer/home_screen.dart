import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../widgets/install_widgets.dart';
import '../widgets/push_widgets.dart';
import '../widgets/language_button.dart';
import '../../l10n/l10n.dart';

IconData categoryIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('electric')) return Icons.electrical_services;
  if (n.contains('plumb')) return Icons.plumbing;
  if (n.startsWith('ac ') || n.contains('air cond')) return Icons.ac_unit;
  if (n.contains('washing')) return Icons.local_laundry_service;
  if (n.contains('refrigerator') || n.contains('fridge') || n.contains('appliance')) return Icons.kitchen;
  if (n.contains('furniture')) return Icons.chair;
  if (n.contains('carpent')) return Icons.carpenter;
  if (n.contains('paint')) return Icons.format_paint;
  if (n.contains('clean')) return Icons.cleaning_services;
  if (n.contains('mechanic') || n.contains('car ')) return Icons.car_repair;
  if (n.contains('cctv') || n.contains('camera')) return Icons.videocam;
  if (n.contains('pest')) return Icons.pest_control;
  return Icons.home_repair_service;
}

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.t.salam(session.user?.firstName ?? '')), actions: const [LanguageButton()]),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-request'),
        onPressed: () => context.push('/requests/new'),
        icon: const Icon(Icons.add),
        label: Text(context.t.postAJob),
      ),
      body: Loader<List<ServiceCategory>>(
        load: session.api.categories,
        builder: (context, cats, reload) => RefreshIndicator(
          onRefresh: reload,
          child: PageBody(
            maxWidth: 960,
            child: ListView(key: const Key('home-list'), padding: const EdgeInsets.all(16), children: [
              const PushBanner(),
              const InstallBanner(),
              const OwedFeeBanner(),
              Text(context.t.whatHelp, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(context.t.homeIntro),
              if (session.config.emergencyEnabled) ...[
                const SizedBox(height: 12),
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: ListTile(
                    leading: const Icon(Icons.bolt),
                    title: Text(context.t.urgentTitle),
                    subtitle: Text(context.t.urgentSubtitle(rs(session.config.emergencyFee))),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Card(
                key: const Key('home-my-workers'),
                child: ListTile(
                  leading: const Icon(Icons.favorite, color: Colors.red),
                  title: Text(context.t.myWorkers),
                  subtitle: Text(context.t.myWorkersHomeHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/my-workers'),
                ),
              ),
              Card(
                key: const Key('home-packages'),
                child: ListTile(
                  leading: Icon(Icons.sell, color: theme.colorScheme.primary),
                  title: Text(context.t.fixedPricePackages),
                  subtitle: Text(context.t.packagesHomeHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/packages'),
                ),
              ),
              const SizedBox(height: 16),
              if (cats.isEmpty)
                EmptyView(icon: Icons.category, title: context.t.noServicesYet)
              else
                GridView.extent(
                  maxCrossAxisExtent: 180,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (final c in cats)
                      Card(
                        margin: EdgeInsets.zero,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => context.push('/requests/new?category=${c.id}'),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(categoryIcon(c.name), size: 36, color: theme.colorScheme.primary),
                              const SizedBox(height: 8),
                              Text(c.name, textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 80),
            ]),
          ),
        ),
      ),
    );
  }

}

/// Tells a customer they owe a late cancellation fee, with a link to the booking to pay it.
class OwedFeeBanner extends StatefulWidget {
  const OwedFeeBanner({super.key});
  @override
  State<OwedFeeBanner> createState() => _OwedFeeBannerState();
}

class _OwedFeeBannerState extends State<OwedFeeBanner> {
  List<CancellationFeeInfo> _owed = [];

  @override
  void initState() {
    super.initState();
    context.read<Session>().api.cancellationFees(status: 'owed').then((list) {
      if (mounted) setState(() => _owed = list);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    if (_owed.isEmpty) return const SizedBox.shrink();
    final total = _owed.fold<double>(0, (sum, f) => sum + (double.tryParse(f.amount) ?? 0));
    final first = _owed.first;
    final theme = Theme.of(context);
    return Card(
      key: const Key('owed-fee-banner'),
      color: theme.colorScheme.errorContainer,
      child: ListTile(
        leading: const Icon(Icons.event_busy),
        title: Text(context.t.feeOwedTitle(rs(total.toStringAsFixed(2)))),
        subtitle: Text(context.t.feeOwedHint),
        trailing: const Icon(Icons.chevron_right),
        onTap: first.bookingId == null ? null : () => context.push('/bookings/${first.bookingId}'),
      ),
    );
  }
}
