import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/location.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../widgets/map_view.dart';

String businessRoleLabel(BuildContext context, String role) => switch (role) {
  'owner' => context.t.roleOwner,
  'manager' => context.t.roleManager,
  _ => context.t.roleStaff,
};

String businessStatusLabel(BuildContext context, String status) => switch (status) {
  'active' => context.t.businessStatusActive,
  'suspended' => context.t.businessStatusSuspended,
  _ => context.t.businessStatusPending,
};

/// The customer's business account: open one, or see its people, places and monthly bills.
class BusinessScreen extends StatefulWidget {
  const BusinessScreen({super.key});
  @override
  State<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends State<BusinessScreen> {
  final _loader = GlobalKey<LoaderState<Business?>>();

  Future<void> _reload() async => _loader.currentState?.reload();

  Future<void> _editDetails(Business? b) async {
    final saved = await Navigator.of(context)
        .push<Business>(MaterialPageRoute(builder: (_) => BusinessFormScreen(existing: b)));
    if (saved != null) await _reload();
  }

  Future<void> _addPerson(Business b) async {
    final r = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _AddPersonDialog(canAddManager: b.isOwner),
    );
    if (r == null || !mounted) return;
    final api = context.read<Session>().api;
    final m = await runAction(context, () => api.addBusinessMember(r.$1, r.$2), success: context.t.personAdded);
    if (m != null) await _reload();
  }

  Future<void> _removePerson(BusinessMemberInfo m) async {
    final t = context.t;
    if (!await confirm(context, t.removePersonQ(m.fullName), ltr(m.phone), ok: t.remove) || !mounted) return;
    final api = context.read<Session>().api;
    final r = await runAction(context, () async {
      await api.removeBusinessMember(m.id);
      return true;
    });
    if (r == true) await _reload();
  }

  Future<void> _addAddress() async {
    final saved = await Navigator.of(context)
        .push<BusinessAddressInfo>(MaterialPageRoute(builder: (_) => const BusinessAddressFormScreen()));
    if (saved != null) await _reload();
  }

  Future<void> _removeAddress(BusinessAddressInfo a) async {
    final t = context.t;
    if (!await confirm(context, t.deleteAddressQ, a.address, ok: t.remove) || !mounted) return;
    final api = context.read<Session>().api;
    final r = await runAction(context, () async {
      await api.deleteBusinessAddress(a.id);
      return true;
    }, success: t.addressDeleted);
    if (r == true) await _reload();
  }

  Future<void> _leave(Business b) async {
    final t = context.t;
    if (!await confirm(context, t.leaveBusiness, t.leaveBusinessQ(b.name), ok: t.leaveBusiness) || !mounted) return;
    final api = context.read<Session>().api;
    final r = await runAction(context, () async {
      await api.leaveBusiness();
      return true;
    }, success: t.leftBusiness);
    if (r == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(title: Text(t.businessAccount)),
      body: PageBody(
        child: Loader<Business?>(
          key: _loader,
          load: context.read<Session>().api.myBusiness,
          builder: (context, b, reload) =>
              RefreshIndicator(onRefresh: reload, child: b == null ? _intro(context) : _details(context, b)),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context) {
    final t = context.t;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Icon(Icons.business, size: 56),
        const SizedBox(height: 12),
        Text(t.openBusinessIntro, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('open-business'),
          onPressed: () => _editDetails(null),
          icon: const Icon(Icons.add_business),
          label: Text(t.openBusinessAccount),
        ),
      ],
    );
  }

  Widget _details(BuildContext context, Business b) {
    final t = context.t;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(b.name, key: const Key('business-name'), style: theme.textTheme.titleLarge),
                    ),
                    StatusChip(
                      b.status == 'suspended' ? 'rejected' : b.status,
                      label: businessStatusLabel(context, b.status),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(businessRoleLabel(context, b.myRole), style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                if (b.status == 'pending') Text(t.businessPendingNote),
                if (b.status == 'suspended')
                  Text(t.businessSuspendedNote(b.adminNote), style: TextStyle(color: theme.colorScheme.error)),
                if (b.isActive)
                  Text(
                    b.monthlyBilling ? t.monthlyBillingOn(rs(b.creditLimit)) : t.monthlyBillingOff,
                    key: const Key('business-billing'),
                  ),
                if (b.balance != null && b.monthlyBilling) ...[
                  const SizedBox(height: 4),
                  Text(
                    t.businessOwes(rs(b.balance!.unbilled), rs(b.balance!.unpaid)),
                    key: const Key('business-balance'),
                  ),
                ],
                if (b.isOwner)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      key: const Key('edit-business'),
                      onPressed: () => _editDetails(b),
                      icon: const Icon(Icons.edit),
                      label: Text(t.edit),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (b.canManage) ...[
          SectionTitle(
            t.businessPeople,
            trailing: TextButton.icon(
              key: const Key('add-person'),
              onPressed: () => _addPerson(b),
              icon: const Icon(Icons.person_add),
              label: Text(t.addPerson),
            ),
          ),
          for (final m in b.members)
            Card(
              child: ListTile(
                key: Key('member-${m.id}'),
                leading: const Icon(Icons.person),
                title: Text(m.fullName),
                subtitle: Text('${ltr(m.phone)} · ${businessRoleLabel(context, m.role)}'),
                trailing: m.role == 'owner' || (m.role == 'manager' && !b.isOwner)
                    ? null
                    : IconButton(
                        key: Key('remove-member-${m.id}'),
                        tooltip: t.remove,
                        icon: const Icon(Icons.person_remove),
                        onPressed: () => _removePerson(m),
                      ),
              ),
            ),
        ],
        SectionTitle(
          t.businessAddresses,
          trailing: b.canManage
              ? TextButton.icon(
                  key: const Key('add-business-address'),
                  onPressed: _addAddress,
                  icon: const Icon(Icons.add_location_alt),
                  label: Text(t.addBusinessAddress),
                )
              : null,
        ),
        if (b.addresses.isEmpty) Text(t.noBusinessAddresses),
        for (final a in b.addresses)
          Card(
            child: ListTile(
              key: Key('business-address-${a.id}'),
              leading: const Icon(Icons.store),
              title: Text(a.name),
              subtitle: Text([a.address, if (a.area.isNotEmpty) a.area].join(', ')),
              trailing: b.canManage
                  ? IconButton(
                      key: Key('remove-address-${a.id}'),
                      tooltip: t.remove,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _removeAddress(a),
                    )
                  : null,
            ),
          ),
        if (b.canManage) ...[SectionTitle(t.businessBills), _Bills(key: ValueKey('bills-${b.balance?.unpaid}'))],
        SectionTitle(t.businessJobs),
        const _Jobs(),
        if (!b.isOwner) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('leave-business'),
            onPressed: () => _leave(b),
            icon: const Icon(Icons.logout),
            label: Text(t.leaveBusiness),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Bills extends StatelessWidget {
  const _Bills({super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Loader<List<BusinessInvoice>>(
      load: context.read<Session>().api.businessInvoices,
      builder: (context, bills, _) => Column(
        children: [
          if (bills.isEmpty) Align(alignment: AlignmentDirectional.centerStart, child: Text(t.noBusinessBills)),
          for (final inv in bills)
            Card(
              child: ListTile(
                key: Key('bill-${inv.id}'),
                leading: Icon(
                  inv.isPaid ? Icons.check_circle : Icons.receipt_long,
                  color: inv.isPaid ? Colors.green : null,
                ),
                title: Text(t.billTitle(inv.number)),
                subtitle: Text(t.billSummary(rs(inv.amount), inv.jobsCount, day(inv.dueDate))),
                trailing: StatusChip(
                  inv.isPaid ? 'completed' : 'open',
                  label: inv.isPaid ? t.billStatusPaid : t.billStatusOpen,
                ),
                onTap: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BusinessBillScreen(id: inv.id))),
              ),
            ),
        ],
      ),
    );
  }
}

class _Jobs extends StatelessWidget {
  const _Jobs();
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Loader<List<ServiceRequest>>(
      load: context.read<Session>().api.businessJobs,
      builder: (context, jobs, _) => Column(
        children: [
          if (jobs.isEmpty) Align(alignment: AlignmentDirectional.centerStart, child: Text(t.noBusinessJobs)),
          for (final j in jobs.take(30))
            Card(
              child: ListTile(
                key: Key('business-job-${j.id}'),
                title: Text(j.title),
                subtitle: Text('${j.categoryName} · ${when(j.preferredTime)}'),
                trailing: StatusChip(j.status),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddPersonDialog extends StatefulWidget {
  const _AddPersonDialog({required this.canAddManager});
  final bool canAddManager;
  @override
  State<_AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends State<_AddPersonDialog> {
  final _phone = TextEditingController();
  String _role = 'staff';
  String? _error;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      title: Text(t.addPerson),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.addPersonHint),
          const SizedBox(height: 12),
          TextField(
            key: const Key('person-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: t.phoneNumber, hintText: '03XX XXXXXXX', errorText: _error),
          ),
          if (widget.canAddManager) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('person-role'),
              initialValue: _role,
              decoration: InputDecoration(labelText: t.roleLabel),
              items: [
                DropdownMenuItem(value: 'staff', child: Text(t.roleStaff)),
                DropdownMenuItem(value: 'manager', child: Text(t.roleManager)),
              ],
              onChanged: (v) => setState(() => _role = v ?? 'staff'),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          key: const Key('person-save'),
          onPressed: () {
            final phone = _phone.text.trim();
            if (phone.replaceAll(RegExp(r'\D'), '').length < 10) return setState(() => _error = t.enterValidPhone);
            Navigator.pop(context, (phone, _role));
          },
          child: Text(t.add),
        ),
      ],
    );
  }
}

/// Open a business account, or change its details (owner).
class BusinessFormScreen extends StatefulWidget {
  const BusinessFormScreen({super.key, this.existing});
  final Business? existing;
  @override
  State<BusinessFormScreen> createState() => _BusinessFormScreenState();
}

class _BusinessFormScreenState extends State<BusinessFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _phone = TextEditingController(text: widget.existing?.contactPhone ?? '');
  late final _email = TextEditingController(text: widget.existing?.email ?? '');
  late final _billing = TextEditingController(text: widget.existing?.billingAddress ?? '');
  late final _ntn = TextEditingController(text: widget.existing?.ntn ?? '');
  bool _busy = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final t = context.t;
    final fields = {
      'name': _name.text.trim(),
      'contact_phone': _phone.text.trim(),
      'email': _email.text.trim(),
      'billing_address': _billing.text.trim(),
      'ntn': _ntn.text.trim(),
    };
    setState(() => _busy = true);
    final api = context.read<Session>().api;
    final saved = await runAction(
      context,
      () => widget.existing == null ? api.openBusiness(fields) : api.updateBusiness(fields),
      success: widget.existing == null ? t.businessOpened : t.businessSaved,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved != null) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? t.openBusinessAccount : t.businessAccount)),
      body: PageBody(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                key: const Key('business-name-field'),
                controller: _name,
                maxLength: 120,
                decoration: InputDecoration(labelText: t.businessNameLabel),
                validator: (v) => (v ?? '').trim().length < 2 ? t.businessNameLabel : null,
              ),
              TextFormField(
                key: const Key('business-phone-field'),
                controller: _phone,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: t.businessPhoneLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('business-email-field'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: t.businessEmailLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('business-billing-field'),
                controller: _billing,
                maxLines: 2,
                decoration: InputDecoration(labelText: t.billingAddressLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('business-ntn-field'),
                controller: _ntn,
                decoration: InputDecoration(labelText: t.ntnLabel),
              ),
              const SizedBox(height: 16),
              FilledButton(key: const Key('save-business'), onPressed: _busy ? null : _save, child: Text(t.save)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Add one of the business's places: a name, a pin on the map, the address and area.
class BusinessAddressFormScreen extends StatefulWidget {
  const BusinessAddressFormScreen({super.key});
  @override
  State<BusinessAddressFormScreen> createState() => _BusinessAddressFormScreenState();
}

class _BusinessAddressFormScreenState extends State<BusinessAddressFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _area = TextEditingController();
  LatLng? _pin;
  bool _busy = false;
  bool _locating = false;

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    final (fix, error) = await LocationService().current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (fix != null) _pin = LatLng(fix.latitude, fix.longitude);
    });
    if (error != null) showInfo(context, error);
  }

  Future<void> _save() async {
    final t = context.t;
    if (!_form.currentState!.validate()) return;
    if (_pin == null) return showInfo(context, t.setPinFirst);
    setState(() => _busy = true);
    final api = context.read<Session>().api;
    final saved = await runAction(
      context,
      () => api.addBusinessAddress({
        'name': _name.text.trim(),
        'address': _address.text.trim(),
        'area': _area.text.trim(),
        'latitude': _pin!.latitude.toStringAsFixed(6),
        'longitude': _pin!.longitude.toStringAsFixed(6),
      }),
      success: t.addressSaved,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved != null) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final config = context.read<Session>().config;
    return Scaffold(
      appBar: AppBar(title: Text(t.addBusinessAddress)),
      body: PageBody(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                key: const Key('baddr-name'),
                controller: _name,
                maxLength: 60,
                decoration: InputDecoration(labelText: t.businessPlaceLabel),
                validator: (v) => (v ?? '').trim().isEmpty ? t.businessPlaceLabel : null,
              ),
              KaamMap(
                key: ValueKey(_pin),
                center: _pin ?? LatLng(config.cityLat, config.cityLng),
                zoom: _pin == null ? 12 : 16,
                pins: [if (_pin != null) MapPin(_pin!, icon: Icons.location_pin, color: Colors.red)],
                onTap: (p) => setState(() => _pin = p),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _pin == null ? t.tapMapToPin : t.pinPlaced,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _locating ? null : _useMyLocation,
                    icon: const Icon(Icons.my_location),
                    label: Text(t.useMyLocation),
                  ),
                ],
              ),
              TextFormField(
                key: const Key('baddr-address'),
                controller: _address,
                decoration: InputDecoration(labelText: t.address),
                validator: (v) => (v ?? '').trim().length < 5 ? t.enterAddress : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('baddr-area'),
                controller: _area,
                decoration: InputDecoration(labelText: t.areaOptional),
              ),
              const SizedBox(height: 16),
              FilledButton(key: const Key('baddr-save'), onPressed: _busy ? null : _save, child: Text(t.save)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One monthly bill with every job on it.
class BusinessBillScreen extends StatelessWidget {
  const BusinessBillScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(title: Text(t.businessBills)),
      body: PageBody(
        child: Loader<BusinessInvoice>(
          load: () => context.read<Session>().api.businessInvoice(id),
          builder: (context, inv, _) {
            final theme = Theme.of(context);
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(t.billTitle(inv.number), style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(t.billSummary(rs(inv.amount), inv.jobsCount, day(inv.dueDate)), key: const Key('bill-summary')),
                const SizedBox(height: 4),
                Text(
                  inv.isPaid ? t.billPaidRef(day(inv.paidAt), inv.paidReference) : t.billPayHow,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                for (final line in inv.lines)
                  Card(
                    child: ListTile(
                      key: Key('bill-line-${line.bookingId}'),
                      title: Text('${line.service} · ${line.title}'),
                      subtitle: Text(t.billLine(day(line.date), line.bookedBy, line.worker)),
                      trailing: Text(rs(line.amount)),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
