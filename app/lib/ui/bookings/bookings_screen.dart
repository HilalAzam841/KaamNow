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

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});
  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  int _live = 0;

  void _onLive() {
    if (mounted) setState(() => _live++);
  }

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

  String _filter = 'active';

  /// Customer taps "Job completed" on a card: confirm, close the job, then open it so they can
  /// rate the worker (and pay or tip) straight away.
  Future<void> _complete(BuildContext context, Session session, Booking b, Future<void> Function() reload) async {
    if (!await confirm(context, context.t.markCompleteQ, context.t.onlyIfDone, ok: context.t.complete)) return;
    if (!context.mounted) return;
    final done = await runAction(context, () => session.api.confirmCompletion(b.id), success: context.t.jobCompleted);
    if (done == null || !context.mounted) return;
    await context.push('/bookings/${b.id}?rate=1');
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    final isWorker = session.user?.isWorker == true;
    return Scaffold(
      appBar: AppBar(title: Text(context.t.tabBookings), actions: const [LanguageButton()]),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'active', label: Text(context.t.filterActive)),
              ButtonSegment(value: 'completed', label: Text(context.t.statusCompleted)),
              ButtonSegment(value: 'cancelled', label: Text(context.t.statusCancelled)),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
        ),
        Expanded(
          child: Loader<Paged<Booking>>(
            key: ValueKey('$_filter-$_live'),
            load: () async {
              if (_filter != 'active') return session.api.bookings(status: _filter);
              final all = await session.api.bookings();
              return Paged(results: all.results.where((b) => b.isActive).toList(), count: all.count);
            },
            builder: (context, page, reload) {
              if (page.results.isEmpty) {
                return EmptyView(
                  icon: Icons.event_busy,
                  title: switch (_filter) {
                    'active' => context.t.noActiveBookings,
                    'completed' => context.t.noCompletedBookings,
                    _ => context.t.noCancelledBookings,
                  },
                  subtitle: _filter == 'active'
                      ? (isWorker ? context.t.noBookingsWorkerHint
                          : context.t.noBookingsCustomerHint)
                      : null,
                );
              }
              return RefreshIndicator(
                onRefresh: reload,
                child: PageBody(
                  child: ListView(padding: const EdgeInsets.all(12), children: [
                    for (final b in page.results)
                      Card(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          ListTile(
                            key: Key('booking-${b.id}'),
                            leading: const Icon(Icons.event_available),
                            title: Text(b.title),
                            subtitle: Text('${isWorker ? b.customerName : b.worker.fullName} · ${rs(b.totalAmount)}\n'
                                '${b.categoryName} · ${whenWindow(b.preferredTime, b.durationMinutes)}'),
                            isThreeLine: true,
                            trailing: StatusChip(b.status),
                            onTap: () async {
                              await context.push('/bookings/${b.id}');
                              reload();
                            },
                          ),
                          // The customer closes the job from here too, without opening the booking.
                          if (!isWorker && b.isActive)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: FilledButton.icon(
                                key: Key('list-complete-${b.id}'),
                                onPressed: () => _complete(context, session, b, reload),
                                icon: const Icon(Icons.task_alt),
                                label: Text(context.t.jobCompletedButton),
                              ),
                            ),
                          // Finished but not rated yet: one tap to the review.
                          if (!isWorker && b.isCompleted && !b.hasReview)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: FilledButton.tonalIcon(
                                key: Key('list-review-${b.id}'),
                                onPressed: () async {
                                  await context.push('/bookings/${b.id}?rate=1');
                                  reload();
                                },
                                icon: const Icon(Icons.star),
                                label: Text(context.t.rateWorker(b.worker.fullName.split(' ').first)),
                              ),
                            ),
                        ]),
                      ),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
