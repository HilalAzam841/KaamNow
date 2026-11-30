import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../models/admin_models.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import 'admin_common.dart';
import 'admin_shell.dart';

/// Business accounts: approve or suspend them, switch on monthly billing with a limit, make monthly bills
/// and mark them paid when the bank transfer arrives.
class AdminBusinessesScreen extends StatefulWidget {
  const AdminBusinessesScreen({super.key});
  @override
  State<AdminBusinessesScreen> createState() => _AdminBusinessesScreenState();
}

class _AdminBusinessesScreenState extends State<AdminBusinessesScreen> {
  String? _view = 'pending';
  final _businesses = GlobalKey<PagedListState<AdminBusiness>>();
  final _bills = GlobalKey<PagedListState<BusinessInvoice>>();

  bool get _showingBills => _view == 'bills-open' || _view == 'bills-paid';

  Future<void> _setStatus(AdminBusiness b, String status, VoidCallback reload) async {
    var note = '';
    if (status == 'suspended') {
      final r = await promptText(
        context,
        'Suspend ${b.name}?',
        label: 'Reason (the owner sees this)',
        ok: 'Suspend',
        required: true,
      );
      if (r == null) return;
      note = r;
    }
    if (!mounted) return;
    final r = await runAction(
      context,
      () => adminApi(context).updateBusiness(b.id, {'status': status, if (note.isNotEmpty) 'admin_note': note}),
      success: status == 'active' ? 'Business approved.' : 'Business suspended.',
    );
    if (r != null) reload();
  }

  Future<void> _billing(AdminBusiness b, VoidCallback reload) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _BillingDialog(business: b),
    );
    if (body == null || !mounted) return;
    final r = await runAction(context, () => adminApi(context).updateBusiness(b.id, body), success: 'Billing saved.');
    if (r != null) reload();
  }

  Future<void> _makeBill(AdminBusiness b, VoidCallback reload) async {
    if (!await confirm(
      context,
      'Make a bill for ${b.name}?',
      'Every job put on the account and not billed yet (${rs(b.balance.unbilled)}) goes on one bill, due in 15 days.',
      ok: 'Make bill',
    )) {
      return;
    }
    if (!mounted) return;
    final inv = await runAction(context, () => adminApi(context).makeBusinessInvoice(b.id));
    if (inv == null || !mounted) return;
    showInfo(context, 'Bill ${inv.number} made: ${rs(inv.amount)} for ${inv.jobsCount} jobs.');
    reload();
  }

  Future<void> _markPaid(BusinessInvoice inv, VoidCallback reload) async {
    final ref = await promptText(
      context,
      'Mark bill ${inv.number} paid?',
      message: '${inv.businessName}: ${rs(inv.amount)}',
      label: 'Bank or cheque reference',
      ok: 'Mark paid',
      required: true,
    );
    if (ref == null || !mounted) return;
    final r = await runAction(
      context,
      () => adminApi(context).markBusinessInvoicePaid(inv.id, ref),
      success: 'Bill marked paid.',
    );
    if (r != null) reload();
  }

  Future<void> _openBill(BusinessInvoice inv) async {
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Bill ${inv.number}'),
        content: SizedBox(
          width: 560,
          child: Loader<BusinessInvoice>(
            load: () => adminApi(context).businessInvoice(inv.id),
            builder: (context, full, _) => ListView(
              shrinkWrap: true,
              children: [
                Text('${full.businessName} · ${rs(full.amount)} · due ${day(full.dueDate)}'),
                if (full.isPaid) Text('Paid ${day(full.paidAt)} · ${full.paidReference}'),
                const Divider(),
                for (final l in full.lines)
                  ListTile(
                    dense: true,
                    title: Text('${l.service} · ${l.title}'),
                    subtitle: Text(
                      '${day(l.date)} · booked by ${l.bookedBy} · worker ${l.worker} · job #${l.bookingId}',
                    ),
                    trailing: Text(rs(l.amount)),
                  ),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
      ),
    );
  }

  Widget _businessTile(AdminBusiness b, VoidCallback reload) {
    final theme = Theme.of(context);
    return Card(
      key: Key('business-${b.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(b.name, style: theme.textTheme.titleMedium)),
                StatusChip(b.status == 'suspended' ? 'rejected' : b.status, label: humanize(b.status)),
              ],
            ),
            Text('Owner ${b.ownerName} · ${b.ownerPhone} · ${b.membersCount} people', style: theme.textTheme.bodySmall),
            if (b.ntn.isNotEmpty || b.email.isNotEmpty)
              Text(
                [if (b.ntn.isNotEmpty) 'NTN ${b.ntn}', if (b.email.isNotEmpty) b.email].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
            Text(
              b.monthlyBilling
                  ? 'Monthly billing on · limit ${rs(b.creditLimit)} · not billed ${rs(b.balance.unbilled)} · unpaid ${rs(b.balance.unpaid)}'
                  : 'Monthly billing off',
              key: Key('business-billing-${b.id}'),
            ),
            if (b.adminNote.isNotEmpty) Text('Note: ${b.adminNote}', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (b.status != 'active')
                  FilledButton(
                    key: Key('approve-business-${b.id}'),
                    onPressed: () => _setStatus(b, 'active', reload),
                    child: Text(b.status == 'pending' ? 'Approve' : 'Make active again'),
                  ),
                OutlinedButton(
                  key: Key('billing-business-${b.id}'),
                  onPressed: () => _billing(b, reload),
                  child: const Text('Monthly billing'),
                ),
                if ((double.tryParse(b.balance.unbilled) ?? 0) > 0)
                  OutlinedButton(
                    key: Key('bill-business-${b.id}'),
                    onPressed: () => _makeBill(b, reload),
                    child: const Text('Make bill'),
                  ),
                if (b.status != 'suspended')
                  TextButton(
                    key: Key('suspend-business-${b.id}'),
                    onPressed: () => _setStatus(b, 'suspended', reload),
                    child: const Text('Suspend'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _billTile(BusinessInvoice inv, VoidCallback reload) => Card(
    key: Key('admin-bill-${inv.id}'),
    child: ListTile(
      title: Text('${inv.number} · ${inv.businessName}'),
      subtitle: Text(
        '${rs(inv.amount)} · ${inv.jobsCount} jobs · due ${day(inv.dueDate)}'
        '${inv.isPaid ? ' · paid ${day(inv.paidAt)} (${inv.paidReference})' : ''}',
      ),
      onTap: () => _openBill(inv),
      trailing: inv.isPaid
          ? const StatusChip('completed', label: 'Paid')
          : FilledButton(
              key: Key('mark-bill-paid-${inv.id}'),
              onPressed: () => _markPaid(inv, reload),
              child: const Text('Mark paid'),
            ),
    ),
  );

  @override
  Widget build(BuildContext context) => AdminPage(
    title: 'Businesses',
    body: Column(
      children: [
        FilterChips(
          options: const [
            ('pending', 'Waiting'),
            ('active', 'Active'),
            ('suspended', 'Suspended'),
            (null, 'All'),
            ('bills-open', 'Unpaid bills'),
            ('bills-paid', 'Paid bills'),
          ],
          selected: _view,
          onSelected: (v) {
            final wasBills = _showingBills;
            setState(() => _view = v);
            if (wasBills == _showingBills) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _businesses.currentState?.reload();
                _bills.currentState?.reload();
              });
            }
          },
        ),
        Expanded(
          child: _showingBills
              ? PagedList<BusinessInvoice>(
                  key: _bills,
                  empty: 'No bills',
                  load: (page) =>
                      adminApi(context).businessInvoices(status: _view == 'bills-paid' ? 'paid' : 'open', page: page),
                  itemBuilder: (context, inv, reload) => _billTile(inv, reload),
                )
              : PagedList<AdminBusiness>(
                  key: _businesses,
                  empty: 'No business accounts',
                  load: (page) => adminApi(context).businesses(status: _view, page: page),
                  itemBuilder: (context, b, reload) => _businessTile(b, reload),
                ),
        ),
      ],
    ),
  );
}

class _BillingDialog extends StatefulWidget {
  const _BillingDialog({required this.business});
  final AdminBusiness business;
  @override
  State<_BillingDialog> createState() => _BillingDialogState();
}

class _BillingDialogState extends State<_BillingDialog> {
  late bool _on = widget.business.monthlyBilling;
  late final _limit = TextEditingController(text: widget.business.creditLimit);
  String? _error;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Monthly billing · ${widget.business.name}'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwitchListTile(
          key: const Key('billing-on'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Jobs can go on a monthly bill'),
          subtitle: const Text('KaamNow pays the worker and bills the business once a month.'),
          value: _on,
          onChanged: (v) => setState(() => _on = v),
        ),
        TextField(
          key: const Key('billing-limit'),
          controller: _limit,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Limit (Rs): jobs not billed plus unpaid bills', errorText: _error),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(
        key: const Key('billing-save'),
        onPressed: () {
          final limit = double.tryParse(_limit.text.trim());
          if (limit == null || limit < 0) return setState(() => _error = 'Enter an amount');
          Navigator.pop(context, {'monthly_billing': _on, 'credit_limit': limit.toStringAsFixed(2)});
        },
        child: const Text('Save'),
      ),
    ],
  );
}
