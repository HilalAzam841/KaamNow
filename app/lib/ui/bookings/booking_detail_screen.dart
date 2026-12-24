import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../api/kaamnow_api.dart';
import '../../core/booking_socket.dart';
import '../../core/checkout_launcher.dart';
import '../../core/dialer.dart';
import '../../core/format.dart';
import '../../core/location.dart';
import '../../core/session.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../widgets/voice_note.dart';
import '../widgets/language_button.dart';
import '../widgets/map_view.dart';
import '../widgets/offer_widgets.dart';
import '../recurring/recurring_screen.dart';
import '../safety/safety.dart';
import 'promo_box.dart';
import 'guarantee_widgets.dart';
import 'job_photos.dart';
import 'parts_section.dart';
import 'tip_widgets.dart';
import '../../core/api_client.dart';
import '../worker/portfolio_screen.dart' show PhotoPicker, pickPortfolioPhoto;
import '../../l10n/l10n.dart';

/// One booking, for either side: status, contact, live tracking, completion, payment, review.
class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({super.key, required this.id, this.photoPicker = pickPortfolioPhoto, this.askRating = false});
  final int id;

  /// Opened right after the customer tapped "Job completed" in the bookings list: ask for the
  /// rating once the booking has loaded.
  final bool askRating;

  /// Picks a photo for a review. Replaced in tests.
  final PhotoPicker photoPicker;
  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  late final Session session = context.read<Session>();
  KaamNowApi get api => session.api;
  late final BookingSocket socket = BookingSocket(bookingId: widget.id, tokens: session.tokens);
  StreamSubscription<SocketEvent>? _sub;

  Booking? _booking;
  ServiceRequest? _request; // customer side: job coordinates for the map
  List<Payment> _payments = [];
  DiscountChoice _discount = const DiscountChoice();
  LiveLocation? _location;
  Object? _error;

  Timer? _shareTimer;
  bool _sharing = false;
  String? _shareError;

  bool get _isWorker => session.user?.isWorker == true;
  bool _ratingAsked = false;

  @override
  void initState() {
    super.initState();
    _sub = socket.events.listen(_onEvent);
    socket.connect();
    _load();
  }

  @override
  void dispose() {
    _shareTimer?.cancel();
    _sub?.cancel();
    socket.close();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final b = await api.booking(widget.id);
      final payments = b.isCompleted ? await api.paymentsForBooking(b.id) : <Payment>[];
      LiveLocation? loc;
      if (b.isActive) {
        loc = await api.location(b.id).catchError((_) => LiveLocation());
      }
      ServiceRequest? req = _request;
      if (!_isWorker && req == null) {
        try {
          req = await api.request(b.requestId);
        } catch (_) {
          // The map just shows the worker without the job pin.
        }
      }
      if (!mounted) return;
      setState(() {
        _booking = b;
        _payments = payments;
        _location = loc;
        _request = req;
        _error = null;
      });
      if (!b.isActive) _stopSharing();
      if (widget.askRating && !_ratingAsked && !_isWorker && b.isCompleted && !b.hasReview) {
        _ratingAsked = true;
        await _review();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _onEvent(SocketEvent e) {
    if (e.type == 'booking.status') {
      _load();
    } else if (e.type == 'location.update') {
      setState(() {
        final p = LocationPoint.fromJson(e.data);
        _location = LiveLocation(latest: p, trail: [...?_location?.trail, p]);
      });
    }
  }

  // ---- worker live location -------------------------------------------
  void _toggleSharing(bool on) => on ? _startSharing() : _stopSharing();

  void _startSharing() {
    setState(() {
      _sharing = true;
      _shareError = null;
    });
    _shareOnce();
    _shareTimer = Timer.periodic(const Duration(seconds: 15), (_) => _shareOnce());
  }

  void _stopSharing() {
    _shareTimer?.cancel();
    _shareTimer = null;
    if (mounted && _sharing) setState(() => _sharing = false);
  }

  Future<void> _shareOnce() async {
    final (fix, error) = await LocationService().current();
    if (!mounted) return;
    if (fix == null) {
      setState(() => _shareError = error);
      return;
    }
    final sentLive = socket.send({
      'type': 'location.update',
      'latitude': fix.latitude,
      'longitude': fix.longitude,
      'accuracy_m': ?fix.accuracy,
      'speed_kmh': ?fix.speedKmh,
      'heading': ?fix.heading,
    });
    if (!sentLive) {
      try {
        await api.shareLocation(widget.id, fix.latitude, fix.longitude,
            accuracy: fix.accuracy, speedKmh: fix.speedKmh, heading: fix.heading);
      } catch (e) {
        if (mounted) setState(() => _shareError = context.t.couldNotSendLocation);
        return;
      }
    }
    if (mounted && _shareError != null) setState(() => _shareError = null);
  }

  // ---- actions ------------------------------------------------------------
  Future<void> _advance(String next) async {
    final b = await runAction(context, () => api.updateBookingStatus(widget.id, next),
        success: context.t.statusUpdated(statusLabel(next)));
    if (b != null) {
      setState(() => _booking = b);
      if (next == 'on_the_way' && !_sharing) _startSharing();
    }
  }

  Future<void> _confirmDone() async {
    if (!await confirm(context, context.t.markCompleteQ, context.t.onlyIfDone, ok: context.t.complete)) return;
    if (!mounted) return;
    final b = await runAction(context, () => api.confirmCompletion(widget.id), success: context.t.jobCompleted);
    if (b == null || !mounted) return;
    await _load();
    // Ask for the rating straight away, while the job is fresh. Skipping keeps the "Rate" button.
    if (mounted && !b.hasReview && !_ratingAsked) {
      _ratingAsked = true;
      await _review();
    }
  }

  Future<void> _markFinished(Booking b) async {
    final again = b.workerFinishedAt != null;
    if (!again && !await confirm(context, context.t.finishedQ, context.t.finishedBody, ok: context.t.iveFinished)) return;
    if (!mounted) return;
    final r = await runAction(context, () => api.markFinished(widget.id),
        success: again ? context.t.reminderSent : context.t.customerAskedToConfirm);
    if (r != null && mounted) setState(() => _booking = r);
  }

  Future<void> _notFinished() async {
    final reason = await promptText(context, context.t.notFinishedYet,
        label: context.t.notFinishedReason, ok: context.t.send, required: true);
    if (reason == null || !mounted) return;
    final r = await runAction(context, () => api.notFinished(widget.id, reason), success: context.t.workerToldNotFinished);
    if (r != null && mounted) setState(() => _booking = r);
  }

  Future<void> _cancel() async {
    final t = context.t;
    String? message;
    if (!_isWorker) {
      // What cancelling now costs. If the check fails, the server still applies the rules.
      final q = await api.cancelQuote(widget.id).then<CancellationQuote?>((q) => q, onError: (_) => null);
      if (!mounted) return;
      if (q != null && !q.isFree) {
        message = q.reason == 'late' ? t.cancelFeeLate(rs(q.fee)) : t.cancelFeeOnTheWay(rs(q.fee));
      } else if (q?.freeUntil != null && q?.feeAfter != null) {
        message = t.cancelFreeUntil(when(q!.freeUntil), rs(q.feeAfter!));
      }
    }
    final reason = await promptText(context, t.cancelBookingQ,
        label: t.reason, ok: t.cancelBooking, required: true, message: message);
    if (reason == null || !mounted) return;
    final b = await runAction(context, () => api.cancelBooking(widget.id, reason), success: context.t.bookingCancelled);
    if (b != null) _load();
  }

  Future<void> _reportNoShow(Booking b) async {
    final t = context.t;
    final opens = b.noShowOpensAt;
    if (opens != null && DateTime.now().isBefore(opens)) {
      return showInfo(context, t.noShowWait(clock(opens)));
    }
    final worker = b.canReportNoShow == 'worker';
    final note = await promptText(context, worker ? t.workerDidNotComeQ : t.customerNotThereQ,
        label: t.noShowNoteLabel, ok: t.reportNoShow);
    if (note == null || !mounted) return;
    final r = await runAction(context, () => api.reportNoShow(widget.id, note: note), success: t.noShowReported);
    if (r != null) _load();
  }

  Future<void> _pay(String method) async {
    final d = _discount;
    final p = await runAction(
        context, () => api.createPayment(widget.id, method, promoCode: d.promoCode, useCredit: d.useCredit));
    if (p == null || !mounted) return;
    if (p.checkout != null) {
      final outcome = await openCheckout(context, p.checkout!);
      if (!mounted) return;
      showInfo(context, switch (outcome) {
        CheckoutOutcome.openedInNewTab => context.t.completePaymentNewTab,
        CheckoutOutcome.returned => context.t.paymentWindowClosed,
        CheckoutOutcome.failed => context.t.onlinePaymentUnavailable,
      });
    } else if (method == 'business') {
      showInfo(context, context.t.paymentConfirmed);
    } else {
      showInfo(context, context.t.payCash);
    }
    _load();
  }

  List<Widget> _feePanel(CancellationFeeInfo f) {
    final t = context.t;
    final theme = Theme.of(context);
    final String text;
    if (_isWorker) {
      text = switch (f.status) {
        'paid' => t.feeWorkerPaid(rs(f.workerShare)),
        'waived' => t.feeWaived,
        _ => t.feeWorkerOwed(rs(f.workerShare)),
      };
    } else {
      text = switch (f.status) {
        'paid' => t.feeCustomerPaid(rs(f.amount)),
        'waived' => t.feeWaived,
        _ => t.feeCustomerOwed(rs(f.amount)),
      };
    }
    final online = context.read<Session>().config.paymentMethods.where((m) => m.code != 'cash' && m.available);
    return [
      const SizedBox(height: 8),
      Text(text, key: const Key('cancel-fee-status'),
          style: f.isOwed && !_isWorker ? TextStyle(color: theme.colorScheme.error) : theme.textTheme.bodyMedium),
      if (f.isOwed && !_isWorker) ...[
        const SizedBox(height: 8),
        if (online.isEmpty)
          Text(t.feePayOffice, style: theme.textTheme.bodySmall)
        else
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in online)
              FilledButton(
                key: Key('fee-pay-${m.code}'),
                onPressed: () => _payFee(f, m.code),
                child: Text(t.payWith(paymentMethodLabel(m.code))),
              ),
          ]),
      ],
    ];
  }

  Future<void> _payFee(CancellationFeeInfo f, String method) async {
    final checkout = await runAction(context, () => api.payCancellationFee(f.id, method));
    if (checkout == null || !mounted) return;
    final outcome = await openCheckout(context, checkout);
    if (!mounted) return;
    showInfo(context, switch (outcome) {
      CheckoutOutcome.openedInNewTab => context.t.completePaymentNewTab,
      CheckoutOutcome.returned => context.t.paymentWindowClosed,
      CheckoutOutcome.failed => context.t.onlinePaymentUnavailable,
    });
    _load();
  }

  Future<void> _confirmCash(Payment p) async {
    if (!await confirm(context, context.t.cashReceivedQ, context.t.confirmCashAmount(rs(p.amount)), ok: context.t.confirm)) return;
    if (!mounted) return;
    await runAction(context, () => api.confirmCashPayment(p.id), success: context.t.paymentConfirmed);
    _load();
  }

  Future<void> _review() async {
    final r = await showDialog<(int, String, List<UploadFile>)>(
        context: context,
        builder: (_) => ReviewDialog(picker: widget.photoPicker, workerName: _booking?.worker.fullName.split(' ').first));
    if (r == null || !mounted) return;
    final t = context.t;
    final review = await runAction(context, () => api.createReview(widget.id, r.$1, r.$2));
    if (review == null || !mounted) return;
    var failed = false;
    for (final photo in r.$3) {
      try {
        await api.addReviewPhoto(review.id, photo);
      } catch (_) {
        failed = true;
      }
    }
    if (!mounted) return;
    showInfo(context, failed ? t.reviewPhotoFailed : t.thanksForReview);
    _load();
  }

  // ---- UI -------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final b = _booking;
    return Scaffold(
      appBar: AppBar(title: Text(b == null ? context.t.booking : context.t.bookingNumber(b.id)), actions: [
        if (b != null && b.canSos)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: FilledButton(
              key: const Key('sos'),
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.red, foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
              onPressed: () async {
                if (await showSosDialog(context, b)) _load();
              },
              child: Text(context.t.sosButton),
            ),
          ),
        if (b != null)
          IconButton(
            tooltip: context.t.chat,
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => context.push('/bookings/${b.id}/chat'),
          ),
        const LanguageButton(),
        if (b != null)
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'report') context.push('/complaints/new?booking=${b.id}');
            },
            itemBuilder: (_) => [PopupMenuItem(value: 'report', child: Text(context.t.reportProblem))],
          ),
      ]),
      body: b == null
          ? (_error != null ? ErrorView(error: _error!, onRetry: _load) : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              onRefresh: _load,
              child: PageBody(
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  if (b.sosStatus != null) SosBanner(status: b.sosStatus!),
                  _header(b),
                  if (b.voiceNote != null)
                    VoiceNotePlayer(
                      seconds: b.voiceNote!.seconds,
                      contentType: b.voiceNote!.contentType,
                      load: () => api.voiceNoteBytes(b.voiceNote!),
                      title: _isWorker ? null : context.t.yourVoiceNote,
                    ),
                  if (b.isActive) ..._contact(b),
                  if (b.isActive) ..._tracking(b),
                  ..._actions(b),
                  if (b.isCompleted && !_isWorker) _reviewCard(b),
                  if (b.jobPhotos.total > 0 || b.jobPhotos.canAddBefore || b.jobPhotos.canAddAfter)
                    JobPhotosSection(
                      key: ValueKey('photos-${b.status}-${b.jobPhotos.total}'),
                      load: () => api.jobPhotos(b.id),
                      loadBytes: api.jobPhotoBytes,
                      add: _isWorker ? (kind, image) => api.addJobPhoto(b.id, kind, image) : null,
                      delete: _isWorker ? (p) => api.deleteJobPhoto(b.id, p.id) : null,
                      picker: widget.photoPicker,
                    ),
                  if (b.parts.count > 0 || b.parts.canAdd)
                    PartsSection(
                      key: ValueKey('parts-${b.status}-${b.parts.count}-${b.partsAmount}'),
                      load: () => api.jobParts(b.id),
                      loadReceipt: api.partReceiptBytes,
                      add: _isWorker
                          ? (p) => api.addJobPart(b.id,
                              name: p.name, quantity: p.quantity, unitPrice: p.unitPrice, receipt: p.receipt)
                          : null,
                      delete: _isWorker ? (p) => api.deleteJobPart(b.id, p.id) : null,
                      approve: _isWorker ? null : (p) => api.approveJobPart(b.id, p.id),
                      reject: _isWorker ? null : (p, reason) => api.rejectJobPart(b.id, p.id, reason),
                      picker: widget.photoPicker,
                      onChanged: _load,
                    ),
                  if (b.isCompleted) ..._payment(b),
                  if (b.isCompleted) TipPanel(booking: b, isWorker: _isWorker, onChanged: _load),
                  if (b.isCompleted) GuaranteePanel(booking: b, isWorker: _isWorker, onChanged: _load),
                  SectionTitle(context.t.timeline),
                  for (final log in b.statusHistory.reversed)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.radio_button_checked, size: 18),
                      title: Text(bookingStatusLabel(log.toStatus)),
                      subtitle: log.note.isEmpty ? null : Text(log.note),
                      trailing: Text(when(log.createdAt)),
                    ),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
    );
  }

  Widget _header(Booking b) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(b.title, style: theme.textTheme.titleLarge)),
            StatusChip(b.status, key: const Key('booking-status')),
          ]),
          Text('${b.categoryName} · ${whenWindow(b.preferredTime, b.durationMinutes)}'),
          if (b.noShowReported != null)
            Padding(
              key: const Key('no-show-banner'),
              padding: const EdgeInsets.only(top: 6),
              child: Text(b.noShowReported == 'worker' ? context.t.noShowWorkerReported : context.t.noShowCustomerReported,
                  style: TextStyle(color: theme.colorScheme.error)),
            ),
          const Divider(height: 24),
          if (_isWorker)
            Row(children: [const Icon(Icons.person), const SizedBox(width: 8), Text(b.customerName, style: theme.textTheme.titleMedium)])
          else
            WorkerSummary(worker: b.worker, onTap: () => context.push('/workers/${b.worker.id}')),
          const Divider(height: 24),
          if (b.packageId != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(key: const Key('booking-package'), children: [
                Icon(Icons.sell, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Text(context.t.fixedPricePackage, style: theme.textTheme.labelLarge),
              ]),
            ),
          _priceRow(b.packageId != null ? context.t.packagePriceLabel : context.t.agreedPrice, rs(b.agreedPrice)),
          if ((double.tryParse(b.emergencyFee) ?? 0) > 0) _priceRow(context.t.emergencyFeeLabel, rs(b.emergencyFee)),
          if ((double.tryParse(b.partsAmount) ?? 0) > 0) _priceRow(context.t.partsLabel, rs(b.partsAmount)),
          _priceRow(context.t.total, rs(b.totalAmount), bold: true),
          if (_isWorker && b.commission != null) ...[
            const SizedBox(height: 6),
            Text(context.t.commissionKeep('${b.commission!['rate_percent']}', rs('${b.commission!['commission_amount']}'), rs('${b.commission!['worker_earning']}')), style: theme.textTheme.bodySmall),
          ],
          if (b.cancelReason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(context.t.cancelledReason(b.cancelReason), style: TextStyle(color: theme.colorScheme.error)),
          ],
          if (b.cancellationFee != null) ..._feePanel(b.cancellationFee!),
        ]),
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(label)),
          Text(value, style: bold ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 16) : null),
        ]),
      );

  List<Widget> _contact(Booking b) {
    final c = b.contact;
    if (c.isEmpty) return const [];
    final phone = c['customer_phone'] ?? c['worker_phone'];
    return [
      SectionTitle(context.t.contact),
      Card(
        child: Column(children: [
          if (phone != null)
            ListTile(
              leading: const Icon(Icons.phone),
              title: Text(ltr('$phone')),
              subtitle: Text(_isWorker ? context.t.customer : context.t.worker),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  key: const Key('booking-call'),
                  tooltip: context.t.call,
                  icon: const Icon(Icons.call),
                  onPressed: () async {
                    final ok = await callNumber('$phone').catchError((_) => false);
                    if (!ok && mounted) showInfo(context, context.t.cannotOpenDialer('$phone'));
                  },
                ),
                IconButton(
                  key: const Key('booking-message'),
                  tooltip: context.t.chat,
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () => context.push('/bookings/${b.id}/chat'),
                ),
              ]),
            ),
          if (c['address'] != null)
            ListTile(leading: const Icon(Icons.home), title: Text('${c['address']}'), subtitle: Text(context.t.jobAddress)),
        ]),
      ),
    ];
  }

  LatLng? get _jobPoint {
    final c = _booking?.contact ?? const {};
    final lat = parseDouble(c['latitude']) ?? _request?.latitude;
    final lng = parseDouble(c['longitude']) ?? _request?.longitude;
    return lat == null || lng == null ? null : LatLng(lat, lng);
  }

  List<Widget> _tracking(Booking b) {
    final job = _jobPoint;
    final latest = _location?.latest;
    final workerPoint = latest == null ? null : LatLng(latest.latitude, latest.longitude);
    final showMap = job != null || workerPoint != null;
    return [
      SectionTitle(_isWorker ? context.t.location : context.t.liveTracking),
      if (!_isWorker)
        Text(
          latest == null
              ? (b.status == 'confirmed' ? context.t.trackingStarts : context.t.waitingForWorkerLocation)
              : '${context.t.workerAway(b.worker.fullName.split(' ').first, latest.distanceKm?.toStringAsFixed(1) ?? '?')}'
                  '${latest.etaMinutes != null ? ' · ${context.t.aboutMinutes(latest.etaMinutes!)}' : ''} (${context.t.updatedAgo(ago(latest.recordedAt))})',
          key: const Key('tracking-text'),
        ),
      if (_isWorker)
        SwitchListTile(
          key: const Key('share-location'),
          contentPadding: EdgeInsets.zero,
          value: _sharing,
          onChanged: _toggleSharing,
          title: Text(context.t.shareLiveLocation),
          subtitle: Text(_shareError ?? (_sharing ? context.t.sendingEvery15 : context.t.off)),
        ),
      if (showMap) ...[
        const SizedBox(height: 8),
        KaamMap(
          key: ValueKey('${workerPoint?.latitude},${workerPoint?.longitude}'),
          center: workerPoint ?? job!,
          zoom: 14,
          trail: [for (final p in _location?.trail ?? <LocationPoint>[]) LatLng(p.latitude, p.longitude)],
          pins: [
            if (job != null) MapPin(job, icon: Icons.home_rounded, color: Colors.red, label: context.t.jobLocation),
            if (workerPoint != null) MapPin(workerPoint, icon: Icons.two_wheeler, color: Colors.blue, label: context.t.worker),
          ],
        ),
      ],
    ];
  }

  /// The customer's review, near the top of a finished booking so it is easy to find.
  Widget _reviewCard(Booking b) {
    final first = b.worker.fullName.split(' ').first;
    final theme = Theme.of(context);
    if (b.hasReview) {
      return Padding(
        key: const Key('reviewed'),
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          const Icon(Icons.check_circle, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(child: Text(context.t.youReviewedThis)),
        ]),
      );
    }
    return Card(
      key: const Key('review-card'),
      margin: const EdgeInsets.only(top: 12),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t.howWasService(first), style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(context.t.rateServiceHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Row(children: [
            for (var i = 0; i < 5; i++) const Icon(Icons.star_outline_rounded, color: Colors.amber, size: 30),
          ]),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('leave-review'),
            onPressed: _review,
            icon: const Icon(Icons.star),
            label: Text(context.t.rateWorker(first)),
          ),
        ]),
      ),
    );
  }

  List<Widget> _actions(Booking b) {
    final buttons = <Widget>[];
    if (_isWorker) {
      final next = b.nextWorkerStatus;
      if (next != null) {
        buttons.add(FilledButton.icon(
          key: const Key('advance-status'),
          onPressed: () => _advance(next),
          icon: const Icon(Icons.arrow_forward),
          label: Text(switch (next) {
            'on_the_way' => context.t.imOnMyWay,
            'arrived' => context.t.iveArrived,
            _ => context.t.startWork,
          }),
        ));
      }
      if (b.status == 'in_progress') {
        if (b.workerFinishedAt == null) {
          buttons.add(FilledButton.icon(
            key: const Key('worker-finished'),
            onPressed: () => _markFinished(b),
            icon: const Icon(Icons.task_alt),
            label: Text(context.t.iveFinished),
          ));
        } else {
          buttons.add(Column(
            key: const Key('waiting-customer-done'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t.waitingForCustomerDone),
              if (b.autoCompleteAt != null)
                Text(context.t.autoCompletesAtWorker(when(b.autoCompleteAt)),
                    style: Theme.of(context).textTheme.bodySmall),
            ],
          ));
          buttons.add(OutlinedButton.icon(
            key: const Key('remind-customer'),
            onPressed: () => _markFinished(b),
            icon: const Icon(Icons.notifications_active),
            label: Text(context.t.remindCustomer),
          ));
        }
      }
    } else if (b.isActive) {
      // The customer can close the job at any active step: workers often skip the
      // "On my way" / "Arrived" / "Start work" taps.
      buttons.add(Column(
        key: const Key('customer-done-hint'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(b.workerFinishedAt != null ? context.t.workerSaysFinished(b.worker.fullName) : context.t.customerDoneHint),
          if (b.autoCompleteAt != null)
            Text(context.t.autoCompletesAt(when(b.autoCompleteAt)), style: Theme.of(context).textTheme.bodySmall),
        ],
      ));
      buttons.add(FilledButton.icon(
        key: const Key('confirm-complete'),
        onPressed: _confirmDone,
        icon: const Icon(Icons.task_alt),
        label: Text(context.t.jobCompletedButton),
      ));
      if (b.workerFinishedAt != null) {
        buttons.add(TextButton(
          key: const Key('not-finished'),
          onPressed: _notFinished,
          child: Text(context.t.notFinishedYet),
        ));
      }
    }
    if (b.canReportNoShow != null) {
      buttons.add(OutlinedButton.icon(
        key: const Key('report-no-show'),
        onPressed: () => _reportNoShow(b),
        icon: const Icon(Icons.person_off),
        label: Text(b.canReportNoShow == 'worker' ? context.t.workerDidNotCome : context.t.customerNotThere),
      ));
    }
    if (const {'confirmed', 'on_the_way', 'arrived'}.contains(b.status)) {
      buttons.add(TextButton(key: const Key('cancel-booking'), onPressed: _cancel, child: Text(context.t.cancelBooking)));
    }
    if (b.isActive) {
      buttons.add(OutlinedButton.icon(
        key: const Key('share-trip'),
        onPressed: () async {
          await showShareSheet(context, b);
          _load();
        },
        icon: const Icon(Icons.share_location),
        label: Text(b.sharingUntil != null ? context.t.sharingOn(clock(b.sharingUntil!)) : context.t.shareTrip),
      ));
    }
    if (!_isWorker && b.status != 'cancelled') {
      buttons.add(OutlinedButton.icon(
        key: const Key('repeat-job'),
        onPressed: () async {
          if (await showRepeatJobSheet(context, b) && mounted) context.push('/recurring');
        },
        icon: const Icon(Icons.repeat),
        label: Text(context.t.repeatThisJob),
      ));
    }
    if (buttons.isEmpty) return const [];
    return [const SizedBox(height: 16), Wrap(spacing: 8, runSpacing: 8, children: buttons)];
  }

  List<Widget> _payment(Booking b) {
    final theme = Theme.of(context);
    final live = _payments.where((p) => p.status == 'pending' || p.status == 'completed').toList();
    final current = live.isEmpty ? null : live.first;
    final widgets = <Widget>[SectionTitle(context.t.payment)];
    if (current?.status == 'completed') {
      widgets.add(Card(
        child: ListTile(
          leading: const Icon(Icons.check_circle, color: Colors.green),
          title: Text(
            [
              context.t.paidAmount(rs(current!.amount)),
              if (current.hasDiscount && !_isWorker) '(${context.t.promoApplied(context.t.promoCode, rs(current.discountAmount))})',
            ].join(' '),
            key: const Key('payment-done'),
          ),
          subtitle: Text([
            context.t.methodRef(paymentMethodLabel(current.method), current.reference),
            if (current.hasRefund)
              _isWorker
                  ? context.t.refundedToCustomer(rs(current.refundedAmount))
                  : context.t.refundedToYou(rs(current.refundedAmount)),
          ].join('\n'), key: const Key('payment-done-detail')),
          trailing: TextButton.icon(
            key: const Key('payment-receipt'),
            onPressed: () => context.push('/payments/${current.id}/receipt'),
            icon: const Icon(Icons.receipt_long),
            label: Text(context.t.viewReceipt),
          ),
        ),
      ));
    } else if (current != null) {
      widgets.add(Card(
        child: ListTile(
          leading: const Icon(Icons.hourglass_top),
          title: Text(context.t.paymentPending(paymentMethodLabel(current.method), rs(current.amount))),
          subtitle: Text(current.method == 'cash'
              ? (_isWorker ? context.t.confirmOncePaid : context.t.waitingForWorkerConfirm)
              : context.t.waitingForGateway),
          trailing: _isWorker && current.method == 'cash'
              ? FilledButton(key: const Key('confirm-cash'), onPressed: () => _confirmCash(current), child: Text(context.t.received))
              : null,
        ),
      ));
    } else if (_isWorker) {
      widgets.add(Text(context.t.customerNotPaid));
    } else {
      final failed = _payments.where((p) => p.status == 'failed' || p.status == 'expired' || p.status == 'disputed');
      final refunded = _payments.where((p) => p.status == 'refunded');
      if (refunded.isNotEmpty) {
        widgets.add(Text(context.t.paymentRefunded(rs(refunded.first.amount)), key: const Key('payment-refunded')));
        widgets.add(Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('refunded-receipt'),
            onPressed: () => context.push('/payments/${refunded.first.id}/receipt'),
            icon: const Icon(Icons.receipt_long),
            label: Text(context.t.viewReceipt),
          ),
        ));
      } else if (failed.isNotEmpty) {
        widgets.add(Text(context.t.lastAttempt(statusLabel(failed.first.status), failed.first.failureReason),
            style: TextStyle(color: theme.colorScheme.error)));
      }
      widgets.add(Text(context.t.amountDue(rs(b.totalAmount))));
      widgets.add(const SizedBox(height: 8));
      widgets.add(PromoBox(bookingId: b.id, onChanged: (d) => setState(() => _discount = d)));
      widgets.add(Wrap(spacing: 8, runSpacing: 8, children: [
        if (b.businessBilling)
          FilledButton.icon(
            key: const Key('pay-business'),
            onPressed: () => _pay('business'),
            icon: const Icon(Icons.business),
            label: Text(context.t.payOnBusinessBill(b.businessName)),
          ),
        for (final m in session.config.paymentMethods)
          OutlinedButton(
            key: Key('pay-${m.code}'),
            onPressed: m.available ? () => _pay(m.code) : null,
            child: Text(m.available ? context.t.payWith(paymentMethodLabel(m.code)) : context.t.comingSoon(paymentMethodLabel(m.code))),
          ),
      ]));
    }
    if (_isWorker) widgets.addAll(_commissionNotes(b));
    return widgets;
  }

  /// When the commission is added if no payment is confirmed, and "I was not paid".
  List<Widget> _commissionNotes(Booking b) {
    final t = context.t;
    final c = b.commission;
    if (c == null) return const [];
    final addedAt = parseDate(c['added_at']);
    final note = switch (c['not_paid_report']) {
      'open' || 'in_review' => t.notPaidChecking,
      _ => addedAt != null && addedAt.isAfter(DateTime.now()) ? t.commissionAddedAt(when(addedAt)) : null,
    };
    return [
      if (note != null) ...[
        const SizedBox(height: 8),
        Text(note, key: const Key('commission-note'), style: Theme.of(context).textTheme.bodySmall),
      ],
      if (c['can_report_not_paid'] == true)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('report-not-paid'),
            onPressed: _reportNotPaid,
            icon: const Icon(Icons.money_off),
            label: Text(t.iWasNotPaid),
          ),
        ),
    ];
  }

  Future<void> _reportNotPaid() async {
    final t = context.t;
    final note = await promptText(context, t.iWasNotPaid, label: t.notPaidNoteLabel, ok: t.send);
    if (note == null || !mounted) return;
    final r = await runAction(context, () => api.reportNotPaid(widget.id, note: note), success: t.notPaidSent);
    if (r != null) _load();
  }
}

const maxReviewPhotos = 3;

/// Stars, an optional comment and up to three photos. Returns (rating, comment, photos).
class ReviewDialog extends StatefulWidget {
  const ReviewDialog({super.key, required this.picker, this.workerName});
  final PhotoPicker picker;

  /// First name of the worker, for "How was Bilal's service?".
  final String? workerName;
  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  int _rating = 5;
  final _comment = TextEditingController();
  final List<UploadFile> _photos = [];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final f = await widget.picker();
    if (f != null && mounted) setState(() => _photos.add(f));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      title: Text(widget.workerName == null || widget.workerName!.isEmpty
          ? t.rateThisJob
          : t.howWasService(widget.workerName!)),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                key: Key('star-$i'),
                onPressed: () => setState(() => _rating = i),
                icon: Icon(i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded, color: Colors.amber, size: 34),
              ),
          ]),
          Center(
            child: Text(
              switch (_rating) {
                1 => t.ratingWord1,
                2 => t.ratingWord2,
                3 => t.ratingWord3,
                4 => t.ratingWord4,
                _ => t.ratingWord5,
              },
              key: const Key('rating-word'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('review-comment'),
            controller: _comment,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: t.reviewCommentLabel,
              hintText: t.reviewCommentHint,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (var i = 0; i < _photos.length; i++)
              Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.memory(_photos[i].bytes, width: 64, height: 64, fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(width: 64, height: 64, child: Icon(Icons.image))),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: InkWell(
                    key: Key('review-photo-remove-$i'),
                    onTap: () => setState(() => _photos.removeAt(i)),
                    child: Tooltip(
                      message: t.reviewRemovePhoto,
                      child: const CircleAvatar(radius: 10, child: Icon(Icons.close, size: 14)),
                    ),
                  ),
                ),
              ]),
            if (_photos.length < maxReviewPhotos)
              OutlinedButton.icon(
                key: const Key('review-add-photo'),
                onPressed: _addPhoto,
                icon: const Icon(Icons.add_a_photo),
                label: Text(t.reviewAddPhotos),
              ),
          ]),
          const SizedBox(height: 4),
          Text(t.reviewPhotosHint('$maxReviewPhotos'), style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          key: const Key('submit-review'),
          onPressed: () => Navigator.pop(context, (_rating, _comment.text.trim(), List<UploadFile>.of(_photos))),
          child: Text(t.submit),
        ),
      ],
    );
  }
}
