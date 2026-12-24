import 'models.dart';

class AdminUser {
  AdminUser({required this.id, required this.phone, required this.fullName, required this.role, this.email,
      this.isActive = true, this.isSuspended = false, this.suspendedReason = '', this.dateJoined, this.lastLogin, this.deletedAt,
      this.cityName, this.area = '', this.services = const []});
  factory AdminUser.fromJson(Map<String, dynamic> j) => AdminUser(
        id: parseInt(j['id']),
        phone: str(j['phone']),
        fullName: str(j['full_name']),
        role: str(j['role']),
        email: j['email'] as String?,
        isActive: j['is_active'] != false,
        isSuspended: j['is_suspended'] == true,
        suspendedReason: str(j['suspended_reason']),
        dateJoined: parseDate(j['date_joined']),
        lastLogin: parseDate(j['last_login']),
        deletedAt: parseDate(j['deleted_at']),
        cityName: j['city_name'] as String?,
        area: str(j['area']),
        services: [for (final s in (j['services'] is List ? j['services'] as List : const [])) str(s)],
      );
  final int id;
  final String phone;
  final String fullName;
  final String role;
  final String? email;
  final bool isActive;
  final bool isSuspended;
  final String suspendedReason;
  final DateTime? dateJoined;
  final DateTime? lastLogin;

  /// When the person deleted their account; the name stays for the payment records.
  final DateTime? deletedAt;
  final String? cityName;
  final String area;
  /// Services a worker offers, e.g. ['Electrician', 'AC technician'].
  final List<String> services;

  /// "Gulberg, Lahore", "Lahore", or '' when unknown.
  String get place => [if (area.isNotEmpty) area, ?cityName].join(', ');
}

/// One line of the user counts: a city, an area or a service.
class UserCount {
  UserCount({required this.key, required this.name, this.customers = 0, this.workers = 0, this.total = 0});
  final String key;
  final String name;
  final int customers;
  final int workers;
  final int total;
}

/// Counts for the admin Users screen (`/admin/users/stats/`).
class AdminUserStats {
  AdminUserStats({this.total = 0, this.customers = 0, this.workers = 0, this.admins = 0, this.suspended = 0,
      this.cities = const [], this.noCity, this.areas = const [], this.services = const []});
  factory AdminUserStats.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> rows(Object? v) => [for (final r in (v is List ? v : const [])) asMap(r)];
    UserCount count(Map<String, dynamic> r, String key, String name) => UserCount(
        key: key, name: name, customers: parseInt(r['customers']), workers: parseInt(r['workers']),
        total: parseInt(r['total'] ?? r['workers']));
    final none = j['no_city'] is Map ? asMap(j['no_city']) : null;
    return AdminUserStats(
      total: parseInt(j['total']),
      customers: parseInt(j['customers']),
      workers: parseInt(j['workers']),
      admins: parseInt(j['admins']),
      suspended: parseInt(j['suspended']),
      cities: [for (final r in rows(j['cities'])) count(r, '${r['id']}', str(r['name']))],
      noCity: none == null ? null : count(none, 'none', 'No city yet'),
      areas: [for (final r in rows(j['areas'])) count(r, str(r['area']), str(r['area']).isEmpty ? 'Area not set' : str(r['area']))],
      services: [for (final r in rows(j['categories'])) count(r, str(r['slug']), str(r['name']))],
    );
  }
  final int total;
  final int customers;
  final int workers;
  final int admins;
  final int suspended;
  final List<UserCount> cities;
  final UserCount? noCity;
  final List<UserCount> areas;
  final List<UserCount> services;
}

class AdminDocument {
  AdminDocument({required this.id, required this.type, required this.filename, required this.status, this.createdAt});
  factory AdminDocument.fromJson(Map<String, dynamic> j) => AdminDocument(
      id: parseInt(j['id']),
      type: str(j['document_type']),
      filename: str(j['original_filename']),
      status: str(j['status']),
      createdAt: parseDate(j['created_at']));
  final int id;
  final String type;
  final String filename;
  final String status;
  final DateTime? createdAt;

  bool get isPdf => filename.toLowerCase().endsWith('.pdf');
}

/// A worker as admins see it: the full profile plus private documents.
class AdminWorker {
  AdminWorker({required this.profile, this.email, this.documents = const [], this.createdAt,
      this.skillTests = const []});
  factory AdminWorker.fromJson(Map<String, dynamic> j) => AdminWorker(
        profile: WorkerProfile.fromJson(j),
        email: j['email'] as String?,
        documents: parseList(j['documents'], AdminDocument.fromJson),
        createdAt: parseDate(j['created_at']),
        skillTests: parseList(j['skill_tests'], SkillTestRow.fromJson),
      );
  final WorkerProfile profile;
  final String? email;
  final List<AdminDocument> documents;
  final DateTime? createdAt;

  /// Each service's skills test and how the worker did.
  final List<SkillTestRow> skillTests;

  bool get skillTestsPassed => skillTests.every((t) => t.passed);

  bool get hasBothCnicSides =>
      documents.any((d) => d.type == 'cnic_front') && documents.any((d) => d.type == 'cnic_back');
}

class AdminComplaint {
  AdminComplaint({required this.complaint, required this.raisedByName, required this.raisedByRole,
      this.againstUserName, this.resolvedAt, this.holdsCommission = false});
  factory AdminComplaint.fromJson(Map<String, dynamic> j) => AdminComplaint(
        complaint: Complaint.fromJson(j),
        raisedByName: str(j['raised_by_name']),
        raisedByRole: str(j['raised_by_role']),
        againstUserName: j['against_user_name'] as String?,
        resolvedAt: parseDate(j['resolved_at']),
        holdsCommission: j['holds_commission'] == true,
      );
  final Complaint complaint;
  final String raisedByName;
  final String raisedByRole;
  final String? againstUserName;
  final DateTime? resolvedAt;

  /// The worker says they were not paid, so the commission waits for this complaint.
  final bool holdsCommission;
}

class AuditEntry {
  AuditEntry({required this.id, required this.actorName, required this.action, required this.targetType,
      required this.targetId, this.metadata = const {}, this.ip, this.createdAt});
  factory AuditEntry.fromJson(Map<String, dynamic> j) => AuditEntry(
      id: parseInt(j['id']),
      actorName: str(j['actor_name']),
      action: str(j['action']),
      targetType: str(j['target_type']),
      targetId: str(j['target_id']),
      metadata: asMap(j['metadata']),
      ip: j['ip_address'] as String?,
      createdAt: parseDate(j['created_at']));
  final int id;
  final String actorName;
  final String action;
  final String targetType;
  final String targetId;
  final Map<String, dynamic> metadata;
  final String? ip;
  final DateTime? createdAt;
}

class AdminCommission {
  AdminCommission({required this.commission, required this.workerName});
  factory AdminCommission.fromJson(Map<String, dynamic> j) =>
      AdminCommission(commission: Commission.fromJson(j), workerName: str(j['worker_name']));
  final Commission commission;
  final String workerName;
}

class FeaturedPlan {
  FeaturedPlan({required this.id, required this.name, required this.durationDays, required this.price, this.isActive = true});
  factory FeaturedPlan.fromJson(Map<String, dynamic> j) => FeaturedPlan(
      id: parseInt(j['id']),
      name: str(j['name']),
      durationDays: parseInt(j['duration_days']),
      price: str(j['price']),
      isActive: j['is_active'] != false);
  final int id;
  final String name;
  final int durationDays;
  final String price;
  final bool isActive;
}

class AdminSubscription {
  AdminSubscription({required this.id, required this.workerName, required this.planName, required this.status,
      required this.amount, this.startsAt, this.endsAt, this.paymentMethod = '', this.createdAt});
  factory AdminSubscription.fromJson(Map<String, dynamic> j) => AdminSubscription(
        id: parseInt(j['id']),
        workerName: str(j['worker_name']),
        planName: str(asMap(j['plan'])['name']),
        status: str(j['status']),
        amount: str(j['amount']),
        startsAt: parseDate(j['starts_at']),
        endsAt: parseDate(j['ends_at']),
        paymentMethod: str(asMap(j['payment'])['method']),
        createdAt: parseDate(j['created_at']),
      );
  final int id;
  final String workerName;
  final String planName;
  final String status;
  final String amount;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String paymentMethod;
  final DateTime? createdAt;
}

class AdminFeaturedListing {
  AdminFeaturedListing({required this.id, required this.workerName, required this.categoryName,
      required this.planName, required this.status, required this.amount, this.endsAt});
  factory AdminFeaturedListing.fromJson(Map<String, dynamic> j) => AdminFeaturedListing(
        id: parseInt(j['id']),
        workerName: str(j['worker_name']),
        categoryName: str(j['category_name']),
        planName: str(asMap(j['plan'])['name']),
        status: str(j['status']),
        amount: str(j['amount']),
        endsAt: parseDate(j['ends_at']),
      );
  final int id;
  final String workerName;
  final String categoryName;
  final String planName;
  final String status;
  final String amount;
  final DateTime? endsAt;
}

class PlatformSettings {
  PlatformSettings({required this.commissionPercent, required this.emergencyFee, required this.emergencyEnabled,
      this.minPayout = '500.00', this.commissionDebtLimit = '0.00', this.referralReward = '0.00',
      this.referralWelcomeCredit = '0.00', this.referralMinBooking = '0.00', this.maxDiscountPercent = '50.00',
      this.reminderSmsEnabled = false, this.noShowGraceMinutes = 30, this.cancellationFeeEnabled = true,
      this.cancellationFreeMinutes = 5, this.cancellationWindowMinutes = 120, this.lateCancellationFee = '200.00',
      this.onTheWayCancellationFee = '300.00', this.tipsEnabled = true, this.tipMaxAmount = '5000.00',
      this.tipWindowDays = 7, this.guaranteeEnabled = true, this.guaranteeDays = 7, this.skillTestEnabled = true,
      this.skillTestQuestions = 5, this.skillTestPassPercent = 70, this.skillTestRetryHours = 24,
      this.offerExpiryMinutes = 3, this.updatedAt});
  factory PlatformSettings.fromJson(Map<String, dynamic> j) => PlatformSettings(
      commissionPercent: str(j['commission_percent']),
      emergencyFee: str(j['emergency_fee']),
      emergencyEnabled: j['emergency_enabled'] == true,
      minPayout: j['min_payout'] == null ? '500.00' : str(j['min_payout']),
      commissionDebtLimit: j['commission_debt_limit'] == null ? '0.00' : str(j['commission_debt_limit']),
      referralReward: j['referral_reward'] == null ? '0.00' : str(j['referral_reward']),
      referralWelcomeCredit: j['referral_welcome_credit'] == null ? '0.00' : str(j['referral_welcome_credit']),
      referralMinBooking: j['referral_min_booking'] == null ? '0.00' : str(j['referral_min_booking']),
      maxDiscountPercent: j['max_discount_percent'] == null ? '50.00' : str(j['max_discount_percent']),
      reminderSmsEnabled: j['reminder_sms_enabled'] == true,
      noShowGraceMinutes: parseInt(j['no_show_grace_minutes'], 30),
      cancellationFeeEnabled: j['cancellation_fee_enabled'] != false,
      cancellationFreeMinutes: parseInt(j['cancellation_free_minutes'], 5),
      cancellationWindowMinutes: parseInt(j['cancellation_window_minutes'], 120),
      lateCancellationFee: j['late_cancellation_fee'] == null ? '200.00' : str(j['late_cancellation_fee']),
      onTheWayCancellationFee: j['on_the_way_cancellation_fee'] == null ? '300.00' : str(j['on_the_way_cancellation_fee']),
      tipsEnabled: j['tips_enabled'] != false,
      tipMaxAmount: j['tip_max_amount'] == null ? '5000.00' : str(j['tip_max_amount']),
      tipWindowDays: parseInt(j['tip_window_days'], 7),
      guaranteeEnabled: j['guarantee_enabled'] != false,
      guaranteeDays: parseInt(j['guarantee_days'], 7),
      skillTestEnabled: j['skill_test_enabled'] != false,
      skillTestQuestions: parseInt(j['skill_test_questions'], 5),
      skillTestPassPercent: parseInt(j['skill_test_pass_percent'], 70),
      skillTestRetryHours: parseInt(j['skill_test_retry_hours'], 24),
      offerExpiryMinutes: parseInt(j['offer_expiry_minutes'], 3),
      updatedAt: parseDate(j['updated_at']));
  final bool cancellationFeeEnabled;
  final int cancellationFreeMinutes;
  final int cancellationWindowMinutes;
  final String lateCancellationFee;
  final String onTheWayCancellationFee;
  final bool tipsEnabled;
  final String tipMaxAmount;
  final int tipWindowDays;
  final bool guaranteeEnabled;
  final int guaranteeDays;
  final bool skillTestEnabled;
  final int skillTestQuestions;
  final int skillTestPassPercent;
  final int skillTestRetryHours;
  final int offerExpiryMinutes;
  final bool reminderSmsEnabled;
  final int noShowGraceMinutes;
  final String referralReward;
  final String referralWelcomeCredit;
  final String referralMinBooking;
  final String maxDiscountPercent;
  final String minPayout;
  final String commissionDebtLimit;
  final String commissionPercent;
  final String emergencyFee;
  final bool emergencyEnabled;
  final DateTime? updatedAt;
}

class WorkerBalance {
  WorkerBalance({required this.workerId, required this.workerName, required this.workerPhone,
      required this.earningsHeld, required this.commissionOwed, required this.balance});
  factory WorkerBalance.fromJson(Map<String, dynamic> j) => WorkerBalance(
      workerId: parseInt(j['worker']),
      workerName: str(j['worker_name']),
      workerPhone: str(j['worker_phone']),
      earningsHeld: str(j['earnings_held']),
      commissionOwed: str(j['commission_owed']),
      balance: str(j['balance']));
  final int workerId;
  final String workerName;
  final String workerPhone;
  final String earningsHeld;
  final String commissionOwed;
  final String balance;
}

class AdminRefund {
  AdminRefund({required this.id, required this.amount, required this.workerShare, required this.method,
      required this.reason, required this.reference, this.complaintId, this.createdByName = '', this.createdAt});
  factory AdminRefund.fromJson(Map<String, dynamic> j) => AdminRefund(
        id: parseInt(j['id']),
        amount: str(j['amount']),
        workerShare: str(j['worker_share']),
        method: str(j['method']),
        reason: str(j['reason']),
        reference: str(j['reference']),
        complaintId: j['complaint'] as int?,
        createdByName: str(j['created_by_name']),
        createdAt: parseDate(j['created_at']),
      );
  final int id;
  final String amount;
  final String workerShare;
  final String method;
  final String reason;
  final String reference;
  final int? complaintId;
  final String createdByName;
  final DateTime? createdAt;
}

/// A payment as admins see it (with who paid, the gateway transaction and refunds).
class AdminPayment {
  AdminPayment({required this.payment, required this.payerName, required this.payerPhone, this.workerName, this.workerCnic = '',
      this.gatewayTransactionId = '', this.refundableAmount = '0.00', this.refunds = const []});
  factory AdminPayment.fromJson(Map<String, dynamic> j) => AdminPayment(
        payment: Payment.fromJson(j),
        payerName: str(j['payer_name']),
        payerPhone: str(j['payer_phone']),
        workerName: j['worker_name'] as String?,
        workerCnic: str(j['worker_cnic']),
        gatewayTransactionId: str(j['gateway_transaction_id']),
        refundableAmount: j['refundable_amount'] == null ? '0.00' : str(j['refundable_amount']),
        refunds: [for (final r in (j['refunds'] as List? ?? const [])) AdminRefund.fromJson(asMap(r))],
      );
  final Payment payment;
  final String payerName;
  final String payerPhone;
  final String? workerName;
  final String workerCnic;
  final String gatewayTransactionId;
  final String refundableAmount;
  final List<AdminRefund> refunds;

  int get id => payment.id;
  bool get canRefund => (double.tryParse(refundableAmount) ?? 0) > 0;
  bool get isDisputed => payment.status == 'disputed';
}

class AdminPromoCode {
  AdminPromoCode({required this.id, required this.code, this.description = '', required this.kind, required this.value,
      this.maxDiscount, this.minOrder = '0.00', this.categoryId, this.categoryName, this.startsAt, this.endsAt,
      this.maxUses, this.maxUsesPerUser = 1, this.firstBookingOnly = false, this.isActive = true, this.uses = 0,
      this.discountGiven = '0.00'});
  factory AdminPromoCode.fromJson(Map<String, dynamic> j) => AdminPromoCode(
        id: parseInt(j['id']),
        code: str(j['code']),
        description: str(j['description']),
        kind: str(j['kind']),
        value: str(j['value']),
        maxDiscount: j['max_discount'] as String?,
        minOrder: str(j['min_order']),
        categoryId: j['category'] as int?,
        categoryName: j['category_name'] as String?,
        startsAt: parseDate(j['starts_at']),
        endsAt: parseDate(j['ends_at']),
        maxUses: j['max_uses'] as int?,
        maxUsesPerUser: j['max_uses_per_user'] == null ? 1 : parseInt(j['max_uses_per_user']),
        firstBookingOnly: j['first_booking_only'] == true,
        isActive: j['is_active'] != false,
        uses: j['uses'] == null ? 0 : parseInt(j['uses']),
        discountGiven: j['discount_given'] == null ? '0.00' : str(j['discount_given']),
      );
  final int id;
  final String code;
  final String description;
  final String kind;
  final String value;
  final String? maxDiscount;
  final String minOrder;
  final int? categoryId;
  final String? categoryName;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int? maxUses;
  final int maxUsesPerUser;
  final bool firstBookingOnly;
  final bool isActive;
  final int uses;
  final String discountGiven;

  bool get isPercent => kind == 'percent';
}

/// A no-show report for admins (`admin/no-shows/`).
class AdminNoShow {
  AdminNoShow({required this.id, required this.bookingId, required this.bookingTitle, this.preferredTime,
      required this.side, required this.reportedByName, required this.againstName, required this.againstRole,
      required this.againstTotal, this.note = '', required this.review, this.adminNote = '', this.createdAt});
  factory AdminNoShow.fromJson(Map<String, dynamic> j) => AdminNoShow(
      id: parseInt(j['id']),
      bookingId: parseInt(j['booking']),
      bookingTitle: str(j['booking_title']),
      preferredTime: parseDate(j['preferred_time']),
      side: str(j['side']),
      reportedByName: str(j['reported_by_name']),
      againstName: str(j['against_name']),
      againstRole: str(j['against_role']),
      againstTotal: parseInt(j['against_total']),
      note: str(j['note']),
      review: str(j['review']),
      adminNote: str(j['admin_note']),
      createdAt: parseDate(j['created_at']));
  final int id;
  final int bookingId;
  final String bookingTitle;
  final DateTime? preferredTime;
  final String side;
  final String reportedByName;
  final String againstName;
  final String againstRole;
  final int againstTotal;
  final String note;
  final String review;
  final String adminNote;
  final DateTime? createdAt;
}

/// An SOS raised during a job, with both phone numbers so an admin can call straight away.
class AdminSosAlert {
  AdminSosAlert({required this.id, required this.bookingId, required this.bookingTitle, this.bookingStatus = '',
      this.address = '', required this.role, required this.raisedByName, required this.raisedByPhone,
      this.otherName = '', this.otherPhone = '', this.otherRole = '', this.latitude, this.longitude,
      this.note = '', required this.status, this.contactsTexted = 0, this.handledByName, this.adminNote = '',
      this.createdAt});
  factory AdminSosAlert.fromJson(Map<String, dynamic> j) {
    final other = asMap(j['other_party']);
    return AdminSosAlert(
      id: parseInt(j['id']),
      bookingId: parseInt(j['booking']),
      bookingTitle: str(j['booking_title']),
      bookingStatus: str(j['booking_status']),
      address: str(j['address']),
      role: str(j['role']),
      raisedByName: str(j['raised_by_name']),
      raisedByPhone: str(j['raised_by_phone']),
      otherName: str(other['name']),
      otherPhone: str(other['phone']),
      otherRole: str(other['role']),
      latitude: j['latitude'] as String?,
      longitude: j['longitude'] as String?,
      note: str(j['note']),
      status: str(j['status']),
      contactsTexted: parseInt(j['contacts_texted']),
      handledByName: j['handled_by_name'] as String?,
      adminNote: str(j['admin_note']),
      createdAt: parseDate(j['created_at']),
    );
  }
  final int id;
  final int bookingId;
  final String bookingTitle;
  final String bookingStatus;
  final String address;
  final String role;
  final String raisedByName;
  final String raisedByPhone;
  final String otherName;
  final String otherPhone;
  final String otherRole;
  final String? latitude;
  final String? longitude;
  final String note;
  final String status;
  final int contactsTexted;
  final String? handledByName;
  final String adminNote;
  final DateTime? createdAt;
}

/// A late cancellation fee as admins see it.
class AdminCancellationFee {
  AdminCancellationFee({required this.id, required this.bookingId, this.bookingTitle = '', required this.reason,
      required this.amount, required this.workerShare, required this.status, this.customerName = '',
      this.workerName = '', this.waivedReason = '', this.createdAt});
  factory AdminCancellationFee.fromJson(Map<String, dynamic> j) => AdminCancellationFee(
        id: parseInt(j['id']),
        bookingId: parseInt(j['booking']),
        bookingTitle: str(j['booking_title']),
        reason: str(j['reason']),
        amount: str(j['amount']),
        workerShare: str(j['worker_share']),
        status: str(j['status']),
        customerName: str(j['customer_name']),
        workerName: str(j['worker_name']),
        waivedReason: str(j['waived_reason']),
        createdAt: parseDate(j['created_at']),
      );
  final int id;
  final int bookingId;
  final String bookingTitle;
  final String reason;
  final String amount;
  final String workerShare;
  final String status;
  final String customerName;
  final String workerName;
  final String waivedReason;
  final DateTime? createdAt;
}

/// A review as admins see it, with hidden photos and the reply.
class AdminReview {
  AdminReview({required this.id, required this.rating, this.comment = '', this.customerName = '',
      this.workerName = '', this.bookingId, this.isVisible = true, this.photos = const [], this.reply = '',
      this.createdAt});
  factory AdminReview.fromJson(Map<String, dynamic> j) => AdminReview(
        id: parseInt(j['id']),
        rating: parseInt(j['rating']),
        comment: str(j['comment']),
        customerName: str(j['customer_name']),
        workerName: str(j['worker_name']),
        bookingId: j['booking'] == null ? null : parseInt(j['booking']),
        isVisible: j['is_visible'] != false,
        photos: parseList(j['photos'], AdminReviewPhoto.fromJson),
        reply: str(j['reply']),
        createdAt: parseDate(j['created_at']),
      );
  final int id;
  final int rating;
  final String comment;
  final String customerName;
  final String workerName;
  final int? bookingId;
  final bool isVisible;
  final List<AdminReviewPhoto> photos;
  final String reply;
  final DateTime? createdAt;
}

class AdminReviewPhoto {
  AdminReviewPhoto({required this.id, required this.image, this.isHidden = false, this.hiddenReason = ''});
  factory AdminReviewPhoto.fromJson(Map<String, dynamic> j) => AdminReviewPhoto(
      id: parseInt(j['id']), image: str(j['image']), isHidden: j['is_hidden'] == true,
      hiddenReason: str(j['hidden_reason']));
  final int id;
  final String image;
  final bool isHidden;
  final String hiddenReason;
}

/// A city as admins see it: its area, services, emergency fee and how many jobs it has.
class AdminCity {
  AdminCity({required this.id, required this.name, this.nameUr = '', required this.latitude, required this.longitude,
      required this.radiusKm, this.isActive = true, this.categories = const [], this.emergencyFee,
      this.sortOrder = 0, this.openRequests = 0, this.totalRequests = 0});
  factory AdminCity.fromJson(Map<String, dynamic> j) => AdminCity(
      id: parseInt(j['id']),
      name: str(j['name']),
      nameUr: str(j['name_ur']),
      latitude: str(j['latitude']),
      longitude: str(j['longitude']),
      radiusKm: str(j['radius_km']),
      isActive: j['is_active'] == true,
      categories: [for (final c in (j['categories'] is List ? j['categories'] as List : const [])) parseInt(c)],
      emergencyFee: j['emergency_fee'] == null ? null : str(j['emergency_fee']),
      sortOrder: parseInt(j['sort_order']),
      openRequests: parseInt(j['open_requests']),
      totalRequests: parseInt(j['total_requests']));
  final int id;
  final String name;
  final String nameUr;
  final String latitude;
  final String longitude;
  final String radiusKm;
  final bool isActive;

  /// Services offered here; empty means every service.
  final List<int> categories;
  final String? emergencyFee;
  final int sortOrder;
  final int openRequests;
  final int totalRequests;
}

/// A skills-test question as admins write it.
class AdminSkillQuestion {
  AdminSkillQuestion({required this.id, required this.category, this.categoryName = '', required this.text,
      this.textUr = '', required this.choices, this.choicesUr = const [], required this.correctChoice,
      this.isActive = true});
  factory AdminSkillQuestion.fromJson(Map<String, dynamic> j) => AdminSkillQuestion(
      id: parseInt(j['id']),
      category: parseInt(j['category']),
      categoryName: str(j['category_name']),
      text: str(j['text']),
      textUr: str(j['text_ur']),
      choices: [for (final c in (j['choices'] as List? ?? const [])) str(c)],
      choicesUr: [for (final c in (j['choices_ur'] as List? ?? const [])) str(c)],
      correctChoice: parseInt(j['correct_choice']),
      isActive: j['is_active'] == true);
  final int id;
  final int category;
  final String categoryName;
  final String text;
  final String textUr;
  final List<String> choices;
  final List<String> choicesUr;
  final int correctChoice;
  final bool isActive;
}


/// A business account as admins see it.
class AdminBusiness {
  AdminBusiness({required this.id, required this.name, this.ownerName = '', this.ownerPhone = '',
      this.contactPhone = '', this.email = '', this.billingAddress = '', this.ntn = '', required this.status,
      this.monthlyBilling = false, this.creditLimit = '0.00', this.adminNote = '', this.membersCount = 0,
      this.balance = const BusinessBalance(), this.createdAt});
  factory AdminBusiness.fromJson(Map<String, dynamic> j) => AdminBusiness(
        id: parseInt(j['id']),
        name: str(j['name']),
        ownerName: str(j['owner_name']),
        ownerPhone: str(j['owner_phone']),
        contactPhone: str(j['contact_phone']),
        email: str(j['email']),
        billingAddress: str(j['billing_address']),
        ntn: str(j['ntn']),
        status: str(j['status']),
        monthlyBilling: j['monthly_billing'] == true,
        creditLimit: str(j['credit_limit']),
        adminNote: str(j['admin_note']),
        membersCount: parseInt(j['members_count']),
        balance: j['balance'] is Map ? BusinessBalance.fromJson(asMap(j['balance'])) : const BusinessBalance(),
        createdAt: parseDate(j['created_at']),
      );
  final int id;
  final String name;
  final String ownerName;
  final String ownerPhone;
  final String contactPhone;
  final String email;
  final String billingAddress;
  final String ntn;
  final String status;
  final bool monthlyBilling;
  final String creditLimit;
  final String adminNote;
  final int membersCount;
  final BusinessBalance balance;
  final DateTime? createdAt;
}


class AdminMembershipPlan {
  AdminMembershipPlan({required this.id, required this.name, this.nameUr = '', this.description = '',
      this.descriptionUr = '', required this.price, this.durationDays = 30, this.discountPercent = '0.00',
      this.maxDiscountPerJob, this.coversEmergencyFee = false, this.priority = false, this.isActive = true,
      this.sortOrder = 0, this.members = 0});
  factory AdminMembershipPlan.fromJson(Map<String, dynamic> j) => AdminMembershipPlan(
        id: parseInt(j['id']),
        name: str(j['name']),
        nameUr: str(j['name_ur']),
        description: str(j['description']),
        descriptionUr: str(j['description_ur']),
        price: str(j['price']),
        durationDays: parseInt(j['duration_days'], 30),
        discountPercent: str(j['discount_percent']),
        maxDiscountPerJob: j['max_discount_per_job'] == null ? null : str(j['max_discount_per_job']),
        coversEmergencyFee: j['covers_emergency_fee'] == true,
        priority: j['priority'] == true,
        isActive: j['is_active'] != false,
        sortOrder: parseInt(j['sort_order']),
        members: parseInt(j['members']),
      );
  final int id;
  final String name;
  final String nameUr;
  final String description;
  final String descriptionUr;
  final String price;
  final int durationDays;
  final String discountPercent;
  final String? maxDiscountPerJob;
  final bool coversEmergencyFee;
  final bool priority;
  final bool isActive;
  final int sortOrder;

  /// Customers with this plan active now.
  final int members;
}

class AdminMembership {
  AdminMembership({required this.id, required this.customerName, this.customerPhone = '', required this.planName,
      required this.status, this.amount = '0.00', this.startsAt, this.endsAt, this.paymentReference = '',
      this.activatedBy, this.createdAt});
  factory AdminMembership.fromJson(Map<String, dynamic> j) => AdminMembership(
        id: parseInt(j['id']),
        customerName: str(j['customer_name']),
        customerPhone: str(j['customer_phone']),
        planName: str(j['plan_name']),
        status: str(j['status']),
        amount: str(j['amount']),
        startsAt: parseDate(j['starts_at']),
        endsAt: parseDate(j['ends_at']),
        paymentReference: str(j['payment_reference']),
        activatedBy: j['activated_by'] == null ? null : parseInt(j['activated_by']),
        createdAt: parseDate(j['created_at']),
      );
  final int id;
  final String customerName;
  final String customerPhone;
  final String planName;
  final String status;
  final String amount;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String paymentReference;
  final int? activatedBy;
  final DateTime? createdAt;
}

/// A support chat in the admin inbox.
class AdminSupportChat {
  AdminSupportChat({required this.id, required this.userName, this.userPhone = '', this.userRole = '',
      required this.status, this.lastMessageAt, this.lastMessagePreview = '', this.unread = 0,
      this.recentJobs = const []});
  factory AdminSupportChat.fromJson(Map<String, dynamic> j) => AdminSupportChat(
        id: parseInt(j['id']),
        userName: str(j['user_name']),
        userPhone: str(j['user_phone']),
        userRole: str(j['user_role']),
        status: str(j['status']),
        lastMessageAt: parseDate(j['last_message_at']),
        lastMessagePreview: str(j['last_message_preview']),
        unread: parseInt(j['admin_unread']),
        recentJobs: parseList(j['recent_jobs'], SupportJob.fromJson),
      );
  final int id;
  final String userName;
  final String userPhone;
  final String userRole;
  final String status;
  final DateTime? lastMessageAt;
  final String lastMessagePreview;

  /// Messages from the user no admin has opened yet.
  final int unread;

  /// The user's last bookings (only in the chat's detail).
  final List<SupportJob> recentJobs;
}

/// One of the user's recent bookings, shown next to their support chat.
class SupportJob {
  SupportJob({required this.id, required this.title, this.category = '', required this.status, this.price = '0.00',
      this.customerName = '', this.workerName = '', this.createdAt});
  factory SupportJob.fromJson(Map<String, dynamic> j) => SupportJob(
        id: parseInt(j['id']),
        title: str(j['title']),
        category: str(j['category']),
        status: str(j['status']),
        price: str(j['agreed_price']),
        customerName: str(j['customer_name']),
        workerName: str(j['worker_name']),
        createdAt: parseDate(j['created_at']),
      );
  final int id;
  final String title;
  final String category;
  final String status;
  final String price;
  final String customerName;
  final String workerName;
  final DateTime? createdAt;
}
