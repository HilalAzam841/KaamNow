import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../models/models.dart';
import 'common.dart';
import '../../l10n/l10n.dart';
import 'level_widgets.dart';

String _negotiationLine(AppLocalizations t, String action, String who, String amount) => switch (action) {
      'offer' => t.negOffer(who, amount),
      'revise' => t.negRevise(who, amount),
      'counter' => t.negCounter(who, amount),
      'agree' => t.negAgree(who, amount),
      'accept' => t.negAccept(who, amount),
      'reject' => t.negReject(who),
      'withdraw' => t.negWithdraw(who),
      _ => '$who $action $amount',
    };

/// Price history of one offer, oldest first.
class NegotiationHistory extends StatelessWidget {
  const NegotiationHistory({super.key, required this.offer, required this.viewerIsCustomer});
  final WorkerOffer offer;
  final bool viewerIsCustomer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final n in offer.negotiations)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(n.party == 'customer' ? Icons.person : Icons.handyman, size: 16, color: theme.colorScheme.outline),
            const SizedBox(width: 6),
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(
                  text: _negotiationLine(
                    context.t,
                    n.action,
                    (n.party == 'customer') == viewerIsCustomer
                        ? context.t.you
                        : (n.party == 'customer' ? context.t.customer : offer.worker.fullName.split(' ').first),
                    n.amount == null ? '' : rs(n.amount),
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (n.message.isNotEmpty) TextSpan(text: ': "${n.message}"'),
              ])),
            ),
            Text(ago(n.createdAt), style: theme.textTheme.bodySmall),
          ]),
        ),
    ]);
  }
}

/// Ask for a counter price (and optional note). Returns (amount, message) or null.
Future<(String, String)?> askCounter(BuildContext context, String current) async {
  final amount = TextEditingController();
  final note = TextEditingController();
  final key = GlobalKey<FormState>();
  return showDialog<(String, String)>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(context.t.counterOffer),
      content: Form(
        key: key,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(context.t.currentPrice(rs(current))),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('counter-amount'),
            controller: amount,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: context.t.yourPrice, prefixText: context.t.rsPrefix),
            validator: (v) {
              final n = double.tryParse((v ?? '').trim());
              if (n == null || n <= 0) return context.t.enterPrice;
              if (n == double.tryParse(current)) return context.t.samePriceAcceptInstead;
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextField(controller: note, decoration: InputDecoration(labelText: context.t.noteOptional)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(context.t.cancel)),
        FilledButton(
          key: const Key('counter-send'),
          onPressed: () {
            if (key.currentState!.validate()) Navigator.pop(c, (amount.text.trim(), note.text.trim()));
          },
          child: Text(context.t.send),
        ),
      ],
    ),
  );
}

/// The time left to answer an offer, ticking down. Calls [onExpired] once when it reaches zero.
/// Turns red for the last 30 seconds.
class OfferCountdown extends StatefulWidget {
  const OfferCountdown({super.key, required this.expiresAt, required this.label, required this.onExpired});
  final DateTime expiresAt;
  final String Function(String time) label;
  final VoidCallback onExpired;

  @override
  State<OfferCountdown> createState() => _OfferCountdownState();
}

class _OfferCountdownState extends State<OfferCountdown> {
  Timer? _tick;
  Timer? _end;
  bool _done = false;

  Duration get _left => widget.expiresAt.difference(DateTime.now());

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(OfferCountdown old) {
    super.didUpdateWidget(old);
    if (old.expiresAt != widget.expiresAt) _start();
  }

  void _start() {
    _stop();
    _done = false;
    final left = _left;
    _end = Timer(left.isNegative ? Duration.zero : left, _finish);
    // The clock is checked too: timers pause while a phone sleeps.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _left <= Duration.zero ? _finish() : setState(() {}));
  }

  void _stop() {
    _tick?.cancel();
    _end?.cancel();
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    _stop();
    widget.onExpired();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final left = _left;
    final seconds = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
    final color = seconds <= 30 ? scheme.error : scheme.primary;
    final time = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.timer_outlined, size: 18, color: color),
      const SizedBox(width: 4),
      Flexible(
        child: Text(widget.label(ltr(time)), style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      ),
    ]);
  }
}

class WorkerSummary extends StatelessWidget {
  const WorkerSummary({super.key, required this.worker, this.onTap, this.trailing});
  final PublicWorker worker;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Row(children: [
        Avatar(name: worker.fullName, url: worker.profilePicture),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(worker.fullName, style: theme.textTheme.titleMedium, overflow: TextOverflow.ellipsis)),
              if (worker.isVerified) ...[
                const SizedBox(width: 4),
                Tooltip(message: context.t.verifiedByKaamnow, child: Icon(Icons.verified, size: 18, color: theme.colorScheme.primary)),
              ],
              if (worker.level != 'new') ...[
                const SizedBox(width: 6),
                LevelChip(worker.level),
              ],
              if (worker.planBadge.isNotEmpty) ...[
                const SizedBox(width: 6),
                StatusChip('badge', label: worker.planBadge),
              ],
            ]),
            const SizedBox(height: 2),
            Wrap(spacing: 12, children: [
              RatingLine(rating: worker.averageRating, count: worker.ratingCount),
              Text(context.t.jobsCount(worker.completedJobs)),
              Text(context.t.yearsExp(worker.experienceYears)),
            ]),
          ]),
        ),
        ?trailing,
      ]),
    );
  }
}
