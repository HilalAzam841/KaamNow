import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../models/admin_models.dart';
import '../widgets/common.dart';
import 'admin_common.dart';
import 'admin_shell.dart';

/// Customer membership: the plans (price, discount, emergency fee, priority) and who has bought them.
class AdminMembershipScreen extends StatefulWidget {
  const AdminMembershipScreen({super.key});
  @override
  State<AdminMembershipScreen> createState() => _AdminMembershipScreenState();
}

class _AdminMembershipScreenState extends State<AdminMembershipScreen> {
  String? _view = 'plans';
  final _plans = GlobalKey<LoaderState<List<AdminMembershipPlan>>>();
  final _members = GlobalKey<PagedListState<AdminMembership>>();

  Future<void> _edit([AdminMembershipPlan? p]) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _PlanDialog(plan: p),
    );
    if (body == null || !mounted) return;
    final api = adminApi(context);
    final r = await runAction(
      context,
      () => p == null ? api.createMembershipPlan(body) : api.updateMembershipPlan(p.id, body),
      success: 'Plan saved.',
    );
    if (r != null) await _plans.currentState?.reload();
  }

  Future<void> _activate(AdminMembership m, VoidCallback reload) async {
    if (!await confirm(
      context,
      'Activate ${m.customerName}\'s membership?',
      'Only when they paid ${rs(m.amount)} another way, for example at the office.',
      ok: 'Activate',
    )) {
      return;
    }
    if (!mounted) return;
    final r = await runAction(context, () => adminApi(context).activateMembership(m.id), success: 'Membership active.');
    if (r != null) reload();
  }

  String _perks(AdminMembershipPlan p) => [
    if ((double.tryParse(p.discountPercent) ?? 0) > 0)
      '${p.discountPercent}% off${p.maxDiscountPerJob != null ? ' (up to ${rs(p.maxDiscountPerJob)} a job)' : ''}',
    if (p.coversEmergencyFee) 'no emergency fee',
    if (p.priority) 'jobs shown first',
  ].join(' · ');

  Widget _planList() => Loader<List<AdminMembershipPlan>>(
    key: _plans,
    load: () => adminApi(context).membershipPlans(),
    builder: (context, plans, _) => ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text(
          'KaamNow pays every member discount, so workers still get their full price. A switched-off plan '
          'cannot be bought, but members keep it until it ends.',
        ),
        const SizedBox(height: 8),
        if (plans.isEmpty) const Text('No plans yet.'),
        for (final p in plans)
          Card(
            child: ListTile(
              key: Key('mplan-${p.id}'),
              title: Text('${p.name} · ${rs(p.price)} / ${p.durationDays} days${p.isActive ? '' : ' · switched off'}'),
              subtitle: Text('${_perks(p)}\n${p.members} active members'),
              isThreeLine: true,
              trailing: IconButton(
                key: Key('edit-mplan-${p.id}'),
                icon: const Icon(Icons.edit),
                tooltip: 'Edit',
                onPressed: () => _edit(p),
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AdminPage(
    title: 'Membership',
    actions: [
      if (_view == 'plans')
        FilledButton.icon(
          key: const Key('new-mplan'),
          onPressed: () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('New plan'),
        ),
    ],
    body: Column(
      children: [
        FilterChips(
          options: const [('plans', 'Plans'), ('active', 'Members'), ('pending_payment', 'Waiting for payment')],
          selected: _view,
          onSelected: (v) {
            final wasPlans = _view == 'plans';
            setState(() => _view = v);
            if (!wasPlans && v != 'plans') {
              WidgetsBinding.instance.addPostFrameCallback((_) => _members.currentState?.reload());
            }
          },
        ),
        Expanded(
          child: _view == 'plans'
              ? _planList()
              : PagedList<AdminMembership>(
                  key: _members,
                  empty: 'Nobody here',
                  load: (page) => adminApi(context).memberships(status: _view, page: page),
                  itemBuilder: (context, m, reload) => Card(
                    child: ListTile(
                      key: Key('membership-${m.id}'),
                      title: Text('${m.customerName} · ${m.planName}'),
                      subtitle: Text(
                        [
                          m.customerPhone,
                          rs(m.amount),
                          if (m.endsAt != null) 'until ${day(m.endsAt)}',
                          if (m.paymentReference.isNotEmpty) m.paymentReference,
                        ].join(' · '),
                      ),
                      trailing: m.status == 'pending_payment'
                          ? FilledButton(
                              key: Key('activate-membership-${m.id}'),
                              onPressed: () => _activate(m, reload),
                              child: const Text('Activate'),
                            )
                          : StatusChip(m.status),
                    ),
                  ),
                ),
        ),
      ],
    ),
  );
}

class _PlanDialog extends StatefulWidget {
  const _PlanDialog({this.plan});
  final AdminMembershipPlan? plan;
  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  late final p = widget.plan;
  late final _name = TextEditingController(text: p?.name ?? '');
  late final _nameUr = TextEditingController(text: p?.nameUr ?? '');
  late final _description = TextEditingController(text: p?.description ?? '');
  late final _descriptionUr = TextEditingController(text: p?.descriptionUr ?? '');
  late final _price = TextEditingController(text: p?.price ?? '');
  late final _days = TextEditingController(text: '${p?.durationDays ?? 30}');
  late final _percent = TextEditingController(text: p?.discountPercent ?? '10');
  late final _max = TextEditingController(text: p?.maxDiscountPerJob ?? '');
  late bool _emergency = p?.coversEmergencyFee ?? true;
  late bool _priority = p?.priority ?? true;
  late bool _active = p?.isActive ?? true;
  String? _error;

  void _save() {
    final price = double.tryParse(_price.text.trim());
    final days = int.tryParse(_days.text.trim());
    final percent = double.tryParse(_percent.text.trim());
    final max = _max.text.trim().isEmpty ? null : double.tryParse(_max.text.trim());
    if (_name.text.trim().isEmpty) return setState(() => _error = 'Give the plan a name.');
    if (price == null || price < 1) return setState(() => _error = 'Enter a price of at least Rs 1.');
    if (days == null || days < 1 || days > 366) return setState(() => _error = 'Days must be 1 to 366.');
    if (percent == null || percent < 0 || percent > 50) return setState(() => _error = 'Discount must be 0 to 50%.');
    if (_max.text.trim().isNotEmpty && (max == null || max < 0)) return setState(() => _error = 'Enter a valid cap.');
    Navigator.pop(context, <String, dynamic>{
      'name': _name.text.trim(),
      'name_ur': _nameUr.text.trim(),
      'description': _description.text.trim(),
      'description_ur': _descriptionUr.text.trim(),
      'price': price.toStringAsFixed(2),
      'duration_days': days,
      'discount_percent': percent.toStringAsFixed(2),
      'max_discount_per_job': max?.toStringAsFixed(2),
      'covers_emergency_fee': _emergency,
      'priority': _priority,
      'is_active': _active,
    });
  }

  Widget _field(String key, TextEditingController c, String label, {bool number = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(
      key: Key(key),
      controller: c,
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
      decoration: InputDecoration(labelText: label),
    ),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(p == null ? 'New membership plan' : 'Edit ${p!.name}'),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field('mp-name', _name, 'Name'),
            _field('mp-name-ur', _nameUr, 'Urdu name (optional)'),
            _field('mp-description', _description, 'Short description (optional)'),
            _field('mp-description-ur', _descriptionUr, 'Urdu description (optional)'),
            Row(
              children: [
                Expanded(child: _field('mp-price', _price, 'Price (Rs)', number: true)),
                const SizedBox(width: 8),
                Expanded(child: _field('mp-days', _days, 'Days', number: true)),
              ],
            ),
            Row(
              children: [
                Expanded(child: _field('mp-percent', _percent, 'Discount on each job (%)', number: true)),
                const SizedBox(width: 8),
                Expanded(child: _field('mp-max', _max, 'Most off one job (Rs, optional)', number: true)),
              ],
            ),
            SwitchListTile(
              key: const Key('mp-emergency'),
              contentPadding: EdgeInsets.zero,
              title: const Text('KaamNow pays the emergency fee'),
              value: _emergency,
              onChanged: (v) => setState(() => _emergency = v),
            ),
            SwitchListTile(
              key: const Key('mp-priority'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Members\' jobs shown first to workers'),
              value: _priority,
              onChanged: (v) => setState(() => _priority = v),
            ),
            SwitchListTile(
              key: const Key('mp-active'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Customers can buy it'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            if (_error != null)
              Text(
                _error!,
                key: const Key('mp-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(key: const Key('mp-save'), onPressed: _save, child: const Text('Save')),
    ],
  );
}
