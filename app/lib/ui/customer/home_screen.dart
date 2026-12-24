import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../theme.dart';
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
              HeroHeading(
                title: context.t.whatHelp,
                highlight: context.t.homeHeroHighlight,
                subtitle: context.t.homeIntro,
              ),
              if (session.config.emergencyEnabled) ...[
                const SizedBox(height: 12),
                Card(
                  color: theme.colorScheme.primaryContainer,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.45))),
                  child: ListTile(
                    leading: const Icon(Icons.bolt),
                    textColor: theme.colorScheme.onPrimaryContainer,
                    title: Text(context.t.urgentTitle),
                    subtitle: Text(isZeroMoney(session.config.emergencyFee)
                        ? context.t.emergencyNoFee
                        : context.t.urgentSubtitle(rs(session.config.emergencyFee))),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              if (cats.isEmpty)
                EmptyView(icon: Icons.category, title: context.t.noServicesYet)
              else
                LayoutBuilder(builder: (context, box) {
                  const gap = 14.0;
                  final columns = ((box.maxWidth + gap) / (340 + gap)).floor().clamp(1, 3);
                  final width = (box.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(spacing: gap, runSpacing: gap, children: [
                    for (final c in cats) SizedBox(width: width, child: CategoryCard(category: c)),
                  ]);
                }),
              const SizedBox(height: 4),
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
              const SizedBox(height: 80),
            ]),
          ),
        ),
      ),
    );
  }

}

/// A service on the home page: icon, name, one line, and a gold "Find ... workers" button.
class CategoryCard extends StatelessWidget {
  const CategoryCard({super.key, required this.category});
  final ServiceCategory category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.t;
    void open() => context.push('/requests/new?category=${category.id}');
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconTile(categoryIcon(category.name)),
            const SizedBox(height: 18),
            Text(category.name,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(t.categoryCardSubtitle(category.name),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 13)),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: open,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: Text(t.findCategoryWorkers(category.name), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ]),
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
