import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/session.dart';
import '../../models/admin_models.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import 'admin_common.dart';
import 'admin_shell.dart';

/// The cities KaamNow works in. Jobs can only be posted inside an active city.
class AdminCitiesScreen extends StatefulWidget {
  const AdminCitiesScreen({super.key});
  @override
  State<AdminCitiesScreen> createState() => _AdminCitiesScreenState();
}

class _AdminCitiesScreenState extends State<AdminCitiesScreen> {
  List<ServiceCategory> _categories = [];

  @override
  void initState() {
    super.initState();
    context.read<Session>().api.categories().then((c) {
      if (mounted) setState(() => _categories = c);
    }).catchError((_) {});
  }

  Future<void> _edit(AdminCity? city, Future<void> Function() reload) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _CityDialog(city: city, categories: _categories),
    );
    if (body == null || !mounted) return;
    final api = adminApi(context);
    await runAction(context, () => city == null ? api.createCity(body) : api.updateCity(city.id, body),
        success: 'City saved. Open the app again to see the change.');
    await reload();
  }

  String _services(AdminCity c) {
    if (c.categories.isEmpty) return 'every service';
    final names = {for (final s in _categories) s.id: s.name};
    return c.categories.map((id) => names[id] ?? '#$id').join(', ');
  }

  @override
  Widget build(BuildContext context) => AdminPage(
        title: 'Cities',
        body: Loader<List<AdminCity>>(
          load: adminApi(context).cities,
          builder: (context, cities, reload) => ListView(padding: const EdgeInsets.all(12), children: [
            Row(children: [
              const Expanded(
                child: Text('Jobs can only be posted inside an active city. Workers set their base inside one too.'),
              ),
              FilledButton.tonalIcon(
                key: const Key('new-city'),
                onPressed: () => _edit(null, reload),
                icon: const Icon(Icons.add),
                label: const Text('Add city'),
              ),
            ]),
            const SizedBox(height: 8),
            for (final c in cities)
              Card(
                child: ListTile(
                  key: Key('city-${c.id}'),
                  leading: Icon(Icons.location_city, color: c.isActive ? null : Theme.of(context).disabledColor),
                  title: Text('${c.name}${c.nameUr.isEmpty ? '' : ' · ${c.nameUr}'}${c.isActive ? '' : ' · switched off'}'),
                  subtitle: Text('${c.radiusKm} km around ${c.latitude}, ${c.longitude} · ${_services(c)} · '
                      'emergency fee ${c.emergencyFee == null ? 'from Settings' : rs(c.emergencyFee!)} · '
                      '${c.openRequests} open of ${c.totalRequests} jobs'),
                  trailing: IconButton(icon: const Icon(Icons.edit), tooltip: 'Edit', onPressed: () => _edit(c, reload)),
                ),
              ),
          ]),
        ),
      );
}

class _CityDialog extends StatefulWidget {
  const _CityDialog({required this.city, required this.categories});
  final AdminCity? city;
  final List<ServiceCategory> categories;
  @override
  State<_CityDialog> createState() => _CityDialogState();
}

class _CityDialogState extends State<_CityDialog> {
  late final _name = TextEditingController(text: widget.city?.name ?? '');
  late final _nameUr = TextEditingController(text: widget.city?.nameUr ?? '');
  late final _lat = TextEditingController(text: widget.city?.latitude ?? '');
  late final _lng = TextEditingController(text: widget.city?.longitude ?? '');
  late final _radius = TextEditingController(text: widget.city?.radiusKm ?? '40');
  late final _fee = TextEditingController(text: widget.city?.emergencyFee ?? '');
  late final _order = TextEditingController(text: '${widget.city?.sortOrder ?? 0}');
  late bool _active = widget.city?.isActive ?? true;
  late final Set<int> _picked = {...?widget.city?.categories};

  Widget _field(String key, String label, TextEditingController c, {String? helper}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          key: Key('city-$key'),
          controller: c,
          decoration: InputDecoration(labelText: label, helperText: helper),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.city == null ? 'Add city' : 'Edit ${widget.city!.name}'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            _field('name', 'Name', _name),
            _field('name-ur', 'Urdu name', _nameUr),
            _field('lat', 'Centre latitude', _lat, helper: 'e.g. 24.8607 for Karachi'),
            _field('lng', 'Centre longitude', _lng, helper: 'e.g. 67.0011 for Karachi'),
            _field('radius', 'Area (km around the centre)', _radius, helper: '5 to 150 km'),
            _field('fee', 'Emergency fee (Rs, blank = from Settings)', _fee),
            _field('order', 'Order in lists', _order),
            SwitchListTile(
              key: const Key('city-active'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Active (takes new jobs)'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const SizedBox(height: 4),
            Text('Services offered (none picked = every service)', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final c in widget.categories)
                FilterChip(
                  key: Key('city-cat-${c.id}'),
                  label: Text(c.name),
                  selected: _picked.contains(c.id),
                  onSelected: (v) => setState(() => v ? _picked.add(c.id) : _picked.remove(c.id)),
                ),
            ]),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          key: const Key('city-save'),
          onPressed: () => Navigator.pop(context, <String, dynamic>{
            'name': _name.text.trim(),
            'name_ur': _nameUr.text.trim(),
            'latitude': _lat.text.trim(),
            'longitude': _lng.text.trim(),
            'radius_km': _radius.text.trim(),
            'emergency_fee': _fee.text.trim().isEmpty ? null : _fee.text.trim(),
            'sort_order': int.tryParse(_order.text.trim()) ?? 0,
            'is_active': _active,
            'categories': _picked.toList(),
          }),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
