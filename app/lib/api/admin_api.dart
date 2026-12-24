import 'dart:typed_data';

import '../core/api_client.dart';
import '../models/admin_models.dart';
import '../models/models.dart';

/// Admin endpoints (`/api/v1/admin/...`). Every call needs an admin account; the server enforces it.
class AdminApi {
  AdminApi(this.client);
  final ApiClient client;

  // ---- overview & reporting ---------------------------------------------
  Future<Map<String, dynamic>> dashboard() async => asMap(await client.get('/admin/dashboard/'));
  Future<Map<String, dynamic>> revenue({String? from, String? to}) async =>
      asMap(await client.get('/admin/revenue/', query: {'date_from': from, 'date_to': to}));
  Future<Map<String, dynamic>> otherRevenue({String? from, String? to}) async =>
      asMap(await client.get('/admin/revenue/other/', query: {'date_from': from, 'date_to': to}));
  /// [period] is 7d, 30d or 12m.
  Future<Map<String, dynamic>> progress(String period) async =>
      asMap(await client.get('/admin/progress/', query: {'period': period}));
  Future<Map<String, dynamic>> reports({String? from, String? to}) async =>
      asMap(await client.get('/admin/reports/', query: {'date_from': from, 'date_to': to}));

  // ---- workers -----------------------------------------------------------
  Future<Paged<AdminWorker>> pendingWorkers({String? search, int page = 1}) async =>
      Paged.parse(await client.get('/admin/workers/pending/', query: {'search': search, 'page': page}),
          AdminWorker.fromJson);
  /// Workers by approval status: 'pending' (waiting), 'verified' (approved) or 'rejected'.
  Future<Paged<AdminWorker>> workers({String status = 'pending', String? search, int page = 1}) async =>
      Paged.parse(await client.get('/admin/workers/', query: {'status': status, 'search': search, 'page': page}),
          AdminWorker.fromJson);
  Future<AdminWorker> worker(int id) async => AdminWorker.fromJson(asMap(await client.get('/admin/workers/$id/')));
  Future<AdminWorker> verifyWorker(int id) async =>
      AdminWorker.fromJson(asMap(await client.post('/admin/workers/$id/verify/')));
  Future<AdminWorker> rejectWorker(int id, String reason) async =>
      AdminWorker.fromJson(asMap(await client.post('/admin/workers/$id/reject/', body: {'reason': reason})));

  /// Raw bytes of a private CNIC/certificate file. Each download is written to the audit log.
  Future<(Uint8List, String)> documentFile(int id) => client.getBytes('/admin/documents/$id/file/');

  // ---- users -------------------------------------------------------------
  /// [city] is a city id or 'none'; [category] is a service slug (workers offering it).
  Future<Paged<AdminUser>> users({String? role, String? search, bool? suspended, bool? deleted, String? city, String? area,
          String? category, int page = 1}) async =>
      Paged.parse(await client.get('/admin/users/', query: {
        'role': role,
        'search': search,
        'is_suspended': suspended,
        'deleted': deleted,
        'city': city,
        'area': area,
        'category': category,
        'page': page,
      }), AdminUser.fromJson);
  /// Counts by role, city, area (when a city is given) and service.
  Future<AdminUserStats> userStats({String? city, String? area}) async =>
      AdminUserStats.fromJson(asMap(await client.get('/admin/users/stats/', query: {'city': city, 'area': area})));
  Future<AdminUser> suspendUser(int id, String reason) async =>
      AdminUser.fromJson(asMap(await client.post('/admin/users/$id/suspend/', body: {'reason': reason})));
  Future<AdminUser> reactivateUser(int id) async =>
      AdminUser.fromJson(asMap(await client.post('/admin/users/$id/reactivate/')));

  // ---- activity ----------------------------------------------------------
  Future<Paged<Booking>> bookings({String? status, String? search, String? from, String? to, int page = 1}) async =>
      Paged.parse(await client.get('/admin/bookings/', query: {
        'status': status,
        'search': search,
        'date_from': from,
        'date_to': to,
        'page': page,
      }), Booking.fromJson);
  /// Before and after photos of a booking, for disputes. Opening a photo is audited.
  Future<List<JobPhoto>> bookingPhotos(int bookingId) async =>
      parseList(await client.get('/admin/bookings/$bookingId/photos/'), JobPhoto.fromJson);
  Future<Uint8List> jobPhotoBytes(JobPhoto photo) async =>
      (await client.getBytes(photo.fileUrl.replaceFirst(RegExp(r'^/api/v1'), ''))).$1;
  /// Parts and materials on a booking. Opening a receipt is audited.
  Future<List<JobPart>> bookingParts(int bookingId) async =>
      parseList(await client.get('/admin/bookings/$bookingId/parts/'), JobPart.fromJson);
  Future<Uint8List> partReceiptBytes(JobPart part) async =>
      (await client.getBytes(part.receiptUrl!.replaceFirst(RegExp(r'^/api/v1'), ''))).$1;
  Future<Paged<ServiceRequest>> requests({String? status, String? search, int page = 1}) async =>
      Paged.parse(await client.get('/admin/requests/', query: {'status': status, 'search': search, 'page': page}),
          ServiceRequest.fromJson);
  Future<Paged<AdminCommission>> commissions({String? status, int page = 1}) async =>
      Paged.parse(await client.get('/admin/commissions/', query: {'status': status, 'page': page}),
          AdminCommission.fromJson);

  // ---- settings & plans --------------------------------------------------
  Future<PlatformSettings> settings() async => PlatformSettings.fromJson(asMap(await client.get('/admin/settings/')));
  Future<PlatformSettings> updateSettings(Map<String, dynamic> fields) async =>
      PlatformSettings.fromJson(asMap(await client.patch('/admin/settings/', body: fields)));

  Future<List<AdminSkillQuestion>> skillQuestions({int? category}) async => Paged.parse(
      await client.get('/admin/skill-questions/', query: {if (category != null) 'category': '$category'}),
      AdminSkillQuestion.fromJson).results;
  Future<AdminSkillQuestion> createSkillQuestion(Map<String, dynamic> fields) async =>
      AdminSkillQuestion.fromJson(asMap(await client.post('/admin/skill-questions/', body: fields)));
  Future<AdminSkillQuestion> updateSkillQuestion(int id, Map<String, dynamic> fields) async =>
      AdminSkillQuestion.fromJson(asMap(await client.patch('/admin/skill-questions/$id/', body: fields)));

  // ---- customer membership ----------------------------------------------------
  Future<List<AdminMembershipPlan>> membershipPlans() async =>
      Paged.parse(await client.get('/admin/membership-plans/'), AdminMembershipPlan.fromJson).results;
  Future<AdminMembershipPlan> createMembershipPlan(Map<String, dynamic> fields) async =>
      AdminMembershipPlan.fromJson(asMap(await client.post('/admin/membership-plans/', body: fields)));
  Future<AdminMembershipPlan> updateMembershipPlan(int id, Map<String, dynamic> fields) async =>
      AdminMembershipPlan.fromJson(asMap(await client.patch('/admin/membership-plans/$id/', body: fields)));
  Future<Paged<AdminMembership>> memberships({String? status, String? search, int page = 1}) async => Paged.parse(
      await client.get('/admin/memberships/', query: {'status': status, 'search': search, 'page': page}),
      AdminMembership.fromJson);
  Future<AdminMembership> activateMembership(int id) async =>
      AdminMembership.fromJson(asMap(await client.post('/admin/memberships/$id/activate/')));

  // ---- business accounts ------------------------------------------------------
  Future<Paged<AdminBusiness>> businesses({String? status, String? search, int page = 1}) async => Paged.parse(
      await client.get('/admin/businesses/', query: {'status': status, 'search': search, 'page': page}),
      AdminBusiness.fromJson);
  Future<AdminBusiness> updateBusiness(int id, Map<String, dynamic> fields) async =>
      AdminBusiness.fromJson(asMap(await client.patch('/admin/businesses/$id/', body: fields)));
  Future<BusinessInvoice> makeBusinessInvoice(int id) async =>
      BusinessInvoice.fromJson(asMap(await client.post('/admin/businesses/$id/invoice/', body: {})));
  Future<Paged<BusinessInvoice>> businessInvoices({int? business, String? status, int page = 1}) async => Paged.parse(
      await client.get('/admin/business-invoices/', query: {'business': business, 'status': status, 'page': page}),
      BusinessInvoice.fromJson);
  Future<BusinessInvoice> businessInvoice(int id) async =>
      BusinessInvoice.fromJson(asMap(await client.get('/admin/business-invoices/$id/')));
  Future<BusinessInvoice> markBusinessInvoicePaid(int id, String reference) async => BusinessInvoice.fromJson(
      asMap(await client.post('/admin/business-invoices/$id/mark-paid/', body: {'reference': reference})));

  Future<List<AdminCity>> cities() async =>
      Paged.parse(await client.get('/admin/cities/'), AdminCity.fromJson).results;
  Future<AdminCity> createCity(Map<String, dynamic> fields) async =>
      AdminCity.fromJson(asMap(await client.post('/admin/cities/', body: fields)));
  Future<AdminCity> updateCity(int id, Map<String, dynamic> fields) async =>
      AdminCity.fromJson(asMap(await client.patch('/admin/cities/$id/', body: fields)));

  Future<List<SubscriptionPlan>> subscriptionPlans() async =>
      Paged.parse(await client.get('/admin/subscription-plans/'), SubscriptionPlan.fromJson).results;
  Future<SubscriptionPlan> updateSubscriptionPlan(int id, Map<String, dynamic> fields) async =>
      SubscriptionPlan.fromJson(asMap(await client.patch('/admin/subscription-plans/$id/', body: fields)));
  Future<SubscriptionPlan> createSubscriptionPlan(Map<String, dynamic> fields) async =>
      SubscriptionPlan.fromJson(asMap(await client.post('/admin/subscription-plans/', body: fields)));

  Future<List<FeaturedPlan>> featuredPlans() async =>
      Paged.parse(await client.get('/admin/featured-plans/'), FeaturedPlan.fromJson).results;
  Future<FeaturedPlan> updateFeaturedPlan(int id, Map<String, dynamic> fields) async =>
      FeaturedPlan.fromJson(asMap(await client.patch('/admin/featured-plans/$id/', body: fields)));
  Future<FeaturedPlan> createFeaturedPlan(Map<String, dynamic> fields) async =>
      FeaturedPlan.fromJson(asMap(await client.post('/admin/featured-plans/', body: fields)));

  Future<Paged<AdminSubscription>> subscriptions({String? status, int page = 1}) async =>
      Paged.parse(await client.get('/admin/subscriptions/', query: {'status': status, 'page': page}),
          AdminSubscription.fromJson);
  Future<AdminSubscription> activateSubscription(int id) async =>
      AdminSubscription.fromJson(asMap(await client.post('/admin/subscriptions/$id/activate/')));

  Future<Paged<AdminFeaturedListing>> featuredListings({String? status, int page = 1}) async =>
      Paged.parse(await client.get('/admin/featured-listings/', query: {'status': status, 'page': page}),
          AdminFeaturedListing.fromJson);
  Future<AdminFeaturedListing> cancelFeaturedListing(int id, String reason) async => AdminFeaturedListing.fromJson(
      asMap(await client.post('/admin/featured-listings/$id/cancel/', body: {'reason': reason})));

  // ---- payouts and commission --------------------------------------------
  Future<Paged<Settlement>> settlements({String? kind, String? status, int page = 1}) async => Paged.parse(
      await client.get('/admin/settlements/', query: {'kind': kind, 'status': status, 'page': page}),
      Settlement.fromJson);
  Future<Settlement> markPayoutPaid(int id, String reference) async => Settlement.fromJson(
      asMap(await client.post('/admin/settlements/$id/mark-paid/', body: {'reference': reference})));
  Future<Settlement> rejectPayout(int id, String reason) async =>
      Settlement.fromJson(asMap(await client.post('/admin/settlements/$id/reject/', body: {'reason': reason})));
  Future<List<WorkerBalance>> workerBalances({bool? owing}) async => parseList(
      await client.get('/admin/worker-balances/', query: {'owing': owing?.toString()}), WorkerBalance.fromJson);
  Future<Settlement> recordCommission(int workerId, String method, String reference) async => Settlement.fromJson(
      asMap(await client.post('/admin/workers/$workerId/record-commission/',
          body: {'method': method, 'reference': reference})));

  // ---- payments, refunds and disputes -------------------------------------
  Future<Paged<AdminPayment>> payments({String? status, String? method, bool? refunded, String? search,
          int page = 1}) async =>
      Paged.parse(
          await client.get('/admin/payments/', query: {
            'status': status,
            'method': method,
            'refunded': refunded?.toString(),
            'search': search,
            'page': page,
          }),
          AdminPayment.fromJson);
  Future<AdminRefund> refundPayment(int id,
          {required String amount,
          required String method,
          required String reason,
          required String reference,
          bool chargeWorker = false,
          int? complaintId}) async =>
      AdminRefund.fromJson(asMap(await client.post('/admin/payments/$id/refund/', body: {
        'amount': amount,
        'method': method,
        'reason': reason,
        'reference': reference,
        'charge_worker': chargeWorker,
        'complaint': ?complaintId,
      })));
  Future<AdminPayment> resolvePayment(int id, String resolution, String note,
          {String? method, String? reference}) async =>
      AdminPayment.fromJson(asMap(await client.post('/admin/payments/$id/resolve/', body: {
        'resolution': resolution,
        'note': note,
        'method': ?method,
        'reference': ?reference,
      })));

  // ---- promo codes ----------------------------------------------------------
  Future<Paged<AdminPromoCode>> promoCodes({bool? active, int page = 1}) async => Paged.parse(
      await client.get('/admin/promo-codes/', query: {'is_active': active?.toString(), 'page': page}),
      AdminPromoCode.fromJson);
  Future<AdminPromoCode> createPromoCode(Map<String, dynamic> body) async =>
      AdminPromoCode.fromJson(asMap(await client.post('/admin/promo-codes/', body: body)));
  Future<AdminPromoCode> updatePromoCode(int id, Map<String, dynamic> body) async =>
      AdminPromoCode.fromJson(asMap(await client.patch('/admin/promo-codes/$id/', body: body)));

  // ---- no-shows ---------------------------------------------------------------
  Future<Paged<AdminNoShow>> noShows({String? review, String? side, int page = 1}) async => Paged.parse(
      await client.get('/admin/no-shows/', query: {'review': review, 'side': side, 'page': page}), AdminNoShow.fromJson);
  Future<AdminNoShow> reviewNoShow(int id, String review, {String note = ''}) async => AdminNoShow.fromJson(
      asMap(await client.post('/admin/no-shows/$id/review/', body: {'review': review, 'note': note})));

  // ---- cancellation fees -----------------------------------------------------
  Future<Paged<AdminReview>> reviews({bool? visible, bool withPhotos = false, int page = 1}) async => Paged.parse(
      await client.get('/admin/reviews/', query: {
        'is_visible': visible?.toString(),
        if (withPhotos) 'with_photos': 'true',
        'page': page,
      }),
      AdminReview.fromJson);
  Future<AdminReview> hideReview(int id, String reason) async =>
      AdminReview.fromJson(asMap(await client.post('/admin/reviews/$id/hide/', body: {'reason': reason})));
  Future<AdminReview> unhideReview(int id) async =>
      AdminReview.fromJson(asMap(await client.post('/admin/reviews/$id/unhide/')));
  Future<AdminReview> removeReviewReply(int id, String reason) async =>
      AdminReview.fromJson(asMap(await client.post('/admin/reviews/$id/remove-reply/', body: {'reason': reason})));
  Future<AdminReview> setReviewPhotoHidden(int id, int photoId, bool hidden, {String reason = ''}) async =>
      AdminReview.fromJson(asMap(await client.post('/admin/reviews/$id/photos/$photoId/${hidden ? 'hide' : 'unhide'}/',
          body: hidden ? {'reason': reason} : null)));

  Future<Paged<GuaranteeClaim>> guaranteeClaims({String? status, int page = 1}) async => Paged.parse(
      await client.get('/admin/guarantee-claims/', query: {'status': status, 'page': page}), GuaranteeClaim.fromJson);

  Future<Paged<TipInfo>> tips({String? status, int page = 1}) async =>
      Paged.parse(await client.get('/admin/tips/', query: {'status': status, 'page': page}), TipInfo.fromJson);

  Future<Paged<AdminCancellationFee>> cancellationFees({String? status, int page = 1}) async => Paged.parse(
      await client.get('/admin/cancellation-fees/', query: {'status': status, 'page': page}),
      AdminCancellationFee.fromJson);
  Future<AdminCancellationFee> waiveCancellationFee(int id, String reason) async => AdminCancellationFee.fromJson(
      asMap(await client.post('/admin/cancellation-fees/$id/waive/', body: {'reason': reason})));
  Future<AdminCancellationFee> recordCancellationFee(int id, String reference) async =>
      AdminCancellationFee.fromJson(asMap(
          await client.post('/admin/cancellation-fees/$id/record-received/', body: {'reference': reference})));

  // ---- service packages ------------------------------------------------------
  Future<Paged<ServicePackage>> packages({bool? hidden, int page = 1}) async => Paged.parse(
      await client.get('/admin/packages/', query: {'is_hidden': hidden?.toString(), 'page': page}),
      ServicePackage.fromJson);
  Future<ServicePackage> hidePackage(int id, String reason) async =>
      ServicePackage.fromJson(asMap(await client.post('/admin/packages/$id/hide/', body: {'reason': reason})));
  Future<ServicePackage> unhidePackage(int id) async =>
      ServicePackage.fromJson(asMap(await client.post('/admin/packages/$id/unhide/')));

  // ---- portfolio photos -------------------------------------------------------
  Future<Paged<PortfolioPhoto>> portfolioPhotos({bool? hidden, int page = 1}) async => Paged.parse(
      await client.get('/admin/portfolio-photos/', query: {'is_hidden': hidden?.toString(), 'page': page}),
      PortfolioPhoto.fromJson);
  Future<PortfolioPhoto> hidePortfolioPhoto(int id, String reason) async => PortfolioPhoto.fromJson(
      asMap(await client.post('/admin/portfolio-photos/$id/hide/', body: {'reason': reason})));
  Future<PortfolioPhoto> unhidePortfolioPhoto(int id) async =>
      PortfolioPhoto.fromJson(asMap(await client.post('/admin/portfolio-photos/$id/unhide/')));

  // ---- SOS alerts -------------------------------------------------------------
  Future<Paged<AdminSosAlert>> sosAlerts({String? status, int page = 1}) async => Paged.parse(
      await client.get('/admin/sos-alerts/', query: {'status': status, 'page': page}), AdminSosAlert.fromJson);
  Future<AdminSosAlert> handleSos(int id, String status, {String note = ''}) async => AdminSosAlert.fromJson(
      asMap(await client.post('/admin/sos-alerts/$id/handle/', body: {'status': status, 'note': note})));

  // ---- complaints & audit ------------------------------------------------
  Future<Paged<AdminComplaint>> complaints({String? status, int page = 1}) async =>
      Paged.parse(await client.get('/admin/complaints/', query: {'status': status, 'page': page}),
          AdminComplaint.fromJson);
  Future<AdminComplaint> updateComplaint(int id, String status, String resolution) async => AdminComplaint.fromJson(
      asMap(await client.post('/admin/complaints/$id/status/', body: {'status': status, 'resolution': resolution})));

  // ---- support chat ------------------------------------------------------
  Future<Paged<AdminSupportChat>> supportChats({String? status, int page = 1}) async => Paged.parse(
      await client.get('/admin/support-chats/', query: {'status': status, 'page': page}), AdminSupportChat.fromJson);
  Future<int> supportWaitingCount() async =>
      parseInt(asMap(await client.get('/admin/support-chats/counts/'))['waiting']);
  Future<AdminSupportChat> supportChat(int id) async =>
      AdminSupportChat.fromJson(asMap(await client.get('/admin/support-chats/$id/')));

  /// Newest 100 messages, returned oldest first. Opening them marks the user's messages read.
  Future<List<SupportMessage>> supportChatMessages(int id) async {
    final page = Paged.parse(await client.get('/admin/support-chats/$id/messages/', query: {'page_size': 100}),
        SupportMessage.fromJson);
    return page.results.reversed.toList();
  }

  Future<SupportMessage> replySupportChat(int id, String body) async =>
      SupportMessage.fromJson(asMap(await client.post('/admin/support-chats/$id/reply/', body: {'body': body})));
  Future<AdminSupportChat> closeSupportChat(int id) async =>
      AdminSupportChat.fromJson(asMap(await client.post('/admin/support-chats/$id/close/')));

  Future<Paged<AuditEntry>> auditLog({String? action, int page = 1}) async =>
      Paged.parse(await client.get('/admin/audit-logs/', query: {'action': action, 'page': page}), AuditEntry.fromJson);
}
