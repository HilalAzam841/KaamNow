import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/live_events.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../widgets/language_button.dart';
import '../../l10n/l10n.dart';

/// The customer's jobs. Reloads by itself when an offer arrives or a job changes (live connection).
class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  final _loader = GlobalKey<LoaderState<Paged<ServiceRequest>>>();

  @override
  void initState() {
    super.initState();
    liveRefresh.addListener(_onLive);
  }

  @override
  void dispose() {
    liveRefresh.removeListener(_onLive);
    super.dispose();
  }

  void _onLive() => _loader.currentState?.reload();

  @override
  Widget build(BuildContext context) {
    final api = context.read<Session>().api;
    return Scaffold(
      appBar: AppBar(title: Text(context.t.tabMyRequests), actions: const [LanguageButton()]),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/requests/new'),
        tooltip: context.t.postAJob,
        child: const Icon(Icons.add),
      ),
      body: Loader<Paged<ServiceRequest>>(
        key: _loader,
        load: () => api.requests(),
        builder: (context, page, reload) {
          if (page.results.isEmpty) {
            return EmptyView(
              icon: Icons.assignment_outlined,
              title: context.t.noRequestsYet,
              subtitle: context.t.noRequestsHint,
              action: FilledButton(onPressed: () => context.push('/requests/new'), child: Text(context.t.postAJob)),
            );
          }
          return RefreshIndicator(
            onRefresh: reload,
            child: PageBody(
              child: ListView(padding: const EdgeInsets.all(12), children: [
                for (final r in page.results)
                  Card(
                    child: ListTile(
                      title: Text(r.title),
                      subtitle: Text('${r.categoryName} · ${whenWindow(r.preferredTime, r.durationMinutes)}\n${context.t.offersCount(r.offersCount)}'),
                      isThreeLine: true,
                      leading: r.isEmergency ? const Icon(Icons.bolt, color: Colors.red) : const Icon(Icons.assignment),
                      trailing: StatusChip(r.status),
                      onTap: () async {
                        await context.push(r.bookingId != null ? '/bookings/${r.bookingId}' : '/requests/${r.id}');
                        reload();
                      },
                    ),
                  ),
              ]),
            ),
          );
        },
      ),
    );
  }
}
