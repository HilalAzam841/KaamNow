import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../models/admin_models.dart';
import '../widgets/common.dart';
import 'admin_common.dart';
import 'admin_shell.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _list = GlobalKey<PagedListState<AdminUser>>();
  String? _filter;
  String _search = '';

  /// Service slug (only while Workers is picked), city id or 'none', and area name.
  String? _service;
  String? _city;
  String? _area;

  AdminUserStats? _stats;
  bool _statsFailed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stats == null && !_statsFailed) _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final s = await adminApi(context).userStats(city: _city, area: _area);
      if (!mounted) return;
      setState(() {
        _stats = s;
        _statsFailed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _statsFailed = true);
    }
  }

  void _reload({bool stats = false}) {
    if (stats) _loadStats();
    WidgetsBinding.instance.addPostFrameCallback((_) => _list.currentState?.reload());
  }

  @override
  Widget build(BuildContext context) {
    final api = adminApi(context);
    final stats = _stats;
    return AdminPage(
      title: 'Users',
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            key: const Key('user-search'),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search name, phone or email', isDense: true),
            onSubmitted: (v) {
              _search = v.trim();
              _list.currentState?.reload();
            },
          ),
        ),
        if (stats != null) _placeBar(stats),
        if (stats != null) _summary(stats),
        FilterChips(
          options: [
            (null, stats == null ? 'All' : 'All (${stats.total})'),
            ('customer', stats == null ? 'Customers' : 'Customers (${stats.customers})'),
            ('worker', stats == null ? 'Workers' : 'Workers (${stats.workers})'),
            ('admin', 'Admins'),
            ('suspended', 'Suspended'),
            ('deleted', 'Deleted'),
          ],
          selected: _filter,
          onSelected: (v) {
            setState(() {
              _filter = v;
              if (v != 'worker') _service = null;
            });
            _reload();
          },
        ),
        if (_filter == 'worker' && stats != null && stats.services.isNotEmpty)
          FilterChips(
            key: const Key('service-chips'),
            options: [
              (null, 'All trades'),
              for (final s in stats.services) (s.key, '${s.name} (${s.total})'),
            ],
            selected: _service,
            onSelected: (v) {
              setState(() => _service = v);
              _reload();
            },
          ),
        Expanded(
          child: PagedList<AdminUser>(
            key: _list,
            empty: 'No users match',
            load: (page) => api.users(
              role: const {'suspended', 'deleted'}.contains(_filter) ? null : _filter,
              deleted: _filter == 'deleted' ? true : null,
              suspended: _filter == 'suspended' ? true : null,
              search: _search,
              city: _city,
              area: _area,
              category: _filter == 'worker' ? _service : null,
              page: page,
            ),
            itemBuilder: (context, u, reload) => Card(
              child: ListTile(
                key: Key('user-${u.id}'),
                leading: Avatar(name: u.fullName),
                title: Text(u.fullName),
                subtitle: Text('${humanize(u.role)}${u.services.isNotEmpty ? ' · ${u.services.join(', ')}' : ''}'
                    '${u.phone.isEmpty ? '' : ' · ${u.phone}'}${u.email != null ? ' · ${u.email}' : ''}\n'
                    '${u.place.isNotEmpty ? '${u.place} · ' : ''}'
                    'Joined ${day(u.dateJoined)}${u.lastLogin != null ? ' · last seen ${ago(u.lastLogin)}' : ''}'
                    '${u.deletedAt != null ? '\nAccount deleted ${day(u.deletedAt)}' : ''}'
                    '${u.isSuspended ? '\nSuspended: ${u.suspendedReason}' : ''}'),
                isThreeLine: true,
                trailing: u.role == 'admin'
                    ? null
                    : u.isSuspended
                        ? OutlinedButton(
                            onPressed: () async {
                              await runAction(context, () => api.reactivateUser(u.id), success: '${u.fullName} reactivated.');
                              reload();
                              _loadStats();
                            },
                            child: const Text('Reactivate'),
                          )
                        : TextButton(
                            key: Key('suspend-${u.id}'),
                            onPressed: () async {
                              final reason = await promptText(context, 'Suspend ${u.fullName}?',
                                  label: 'Reason', ok: 'Suspend', required: true);
                              if (reason == null || !context.mounted) return;
                              await runAction(context, () => api.suspendUser(u.id, reason),
                                  success: '${u.fullName} suspended and signed out everywhere.');
                              reload();
                              _loadStats();
                            },
                            child: const Text('Suspend'),
                          ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  /// City and area pickers, each option showing how many customers and workers it has.
  Widget _placeBar(AdminUserStats stats) {
    String label(UserCount c) => '${c.name} (${c.total})';
    final everyone = stats.cities.fold<int>(stats.noCity?.total ?? 0, (n, c) => n + c.total);
    final cityItems = <DropdownMenuItem<String?>>[
      DropdownMenuItem(value: null, child: Text('All cities ($everyone)')),
      for (final c in stats.cities) DropdownMenuItem(value: c.key, child: Text(label(c))),
      if (stats.noCity != null && stats.noCity!.total > 0)
        DropdownMenuItem(value: 'none', child: Text(label(stats.noCity!))),
    ];
    final areaItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem(value: null, child: Text('All areas')),
      for (final a in stats.areas)
        if (a.key.isNotEmpty) DropdownMenuItem(value: a.key, child: Text(label(a))),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(spacing: 16, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Icon(Icons.place_outlined, size: 20),
        DropdownButton<String?>(
          key: const Key('city-filter'),
          value: cityItems.any((i) => i.value == _city) ? _city : null,
          underline: const SizedBox(),
          items: cityItems,
          onChanged: (v) {
            setState(() {
              _city = v;
              _area = null;
            });
            _reload(stats: true);
          },
        ),
        if (_city != null && _city != 'none')
          DropdownButton<String?>(
            key: const Key('area-filter'),
            value: areaItems.any((i) => i.value == _area) ? _area : null,
            underline: const SizedBox(),
            hint: const Text('All areas'),
            items: areaItems,
            onChanged: (v) {
              setState(() => _area = v);
              _reload(stats: true);
            },
          ),
      ]),
    );
  }

  /// Totals for the picked place: e.g. "Lahore · Gulberg: 12 customers, 5 workers".
  Widget _summary(AdminUserStats stats) {
    final where = [
      if (_city == 'none') 'No city yet' else if (_city != null) stats.cities.where((c) => c.key == _city).map((c) => c.name).firstOrNull,
      if (_area != null) _area,
    ].whereType<String>().join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          key: const Key('user-summary'),
          '${where.isEmpty ? 'Everyone' : where}: ${stats.customers} customers · ${stats.workers} workers'
          '${stats.suspended > 0 ? ' · ${stats.suspended} suspended' : ''}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}
