from decimal import Decimal

from django.conf import settings
from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models
from django.db.models import Q

from apps.common.models import TimeStampedModel


class PlatformSettings(TimeStampedModel):
    """Singleton row holding admin-configurable business settings."""

    commission_percent = models.DecimalField(
        max_digits=5, decimal_places=2, default=Decimal("10.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("50"))],
    )
    emergency_fee = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("0.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("10000"))],
        help_text="Flat fee added to emergency (urgent) bookings. Kept by the platform. 0 = no fee.",
    )
    emergency_enabled = models.BooleanField(default=True)
    min_payout = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("500.00"),
        validators=[MinValueValidator(Decimal("1")), MaxValueValidator(Decimal("100000"))],
        help_text="Smallest balance a worker can ask to be paid out.",
    )
    commission_debt_limit = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("5000.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("1000000"))],
        help_text="Workers who owe more cash commission than this cannot send offers until they pay. 0 = no limit.",
    )
    referral_reward = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("200.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("10000"))],
        help_text="Given to the inviter when the person they invited pays their first booking. 0 turns it off.",
    )
    referral_welcome_credit = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("100.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("10000"))],
        help_text="Credit a new customer gets for signing up with an invite code.",
    )
    referral_min_booking = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("500.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("1000000"))],
        help_text="The first booking must be at least this much for the inviter to be rewarded.",
    )
    max_discount_percent = models.DecimalField(
        max_digits=5, decimal_places=2, default=Decimal("50.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("90"))],
        help_text="Promo codes and credit together can take at most this share off a booking.",
    )
    reminder_sms_enabled = models.BooleanField(
        default=False,
        help_text="Also send the one-hour job reminder by SMS (costs money per message). Push and in-app "
                  "reminders are always sent.",
    )
    no_show_grace_minutes = models.PositiveSmallIntegerField(
        default=30, validators=[MinValueValidator(10), MaxValueValidator(180)],
        help_text="How long after the start time (worker) or after arriving (customer) a no-show can be reported.",
    )
    cancellation_fee_enabled = models.BooleanField(
        default=True, help_text="Charge customers who cancel late. The fee goes to the worker, less commission.")
    cancellation_free_minutes = models.PositiveSmallIntegerField(
        default=5, validators=[MaxValueValidator(60)],
        help_text="Cancelling this soon after booking is always free (the customer changed their mind).")
    cancellation_window_minutes = models.PositiveSmallIntegerField(
        default=120, validators=[MinValueValidator(15), MaxValueValidator(1440)],
        help_text="Cancelling less than this long before the start time costs the late fee.")
    late_cancellation_fee = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("200.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("5000"))],
        help_text="Fee for cancelling inside the window, before the worker sets off. 0 turns it off.")
    on_the_way_cancellation_fee = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("300.00"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("5000"))],
        help_text="Fee for cancelling after the worker set off or arrived. 0 turns it off.")
    tips_enabled = models.BooleanField(
        default=True, help_text="Customers can tip the worker after a job. The whole tip goes to the worker.")
    tip_max_amount = models.DecimalField(
        max_digits=10, decimal_places=2, default=Decimal("5000.00"),
        validators=[MinValueValidator(Decimal("100")), MaxValueValidator(Decimal("50000"))],
        help_text="The largest tip a customer can give for one job.")
    tip_window_days = models.PositiveSmallIntegerField(
        default=7, validators=[MinValueValidator(1), MaxValueValidator(60)],
        help_text="Customers can tip for this many days after a job is completed.")
    guarantee_enabled = models.BooleanField(
        default=True, help_text="Customers can ask the worker for a free fix if a problem comes back after a job.")
    guarantee_days = models.PositiveSmallIntegerField(
        default=7, validators=[MinValueValidator(1), MaxValueValidator(90)],
        help_text="Customers can make a guarantee claim for this many days after a job is completed.")
    skill_test_enabled = models.BooleanField(
        default=True, help_text="New workers must pass a short quiz for each service that has questions before "
                                "an admin can approve them.")
    skill_test_questions = models.PositiveSmallIntegerField(
        default=5, validators=[MinValueValidator(3), MaxValueValidator(20)],
        help_text="How many questions each skills test asks (fewer if the service has fewer).")
    skill_test_pass_percent = models.PositiveSmallIntegerField(
        default=70, validators=[MinValueValidator(40), MaxValueValidator(100)],
        help_text="The share of right answers needed to pass.")
    skill_test_retry_hours = models.PositiveSmallIntegerField(
        default=24, validators=[MaxValueValidator(168)],
        help_text="How long a worker waits before trying a failed test again. 0 = right away.")
    offer_expiry_minutes = models.PositiveSmallIntegerField(
        default=3, validators=[MaxValueValidator(1440)],
        help_text="How long the customer has to answer a worker's offer before it disappears. 0 = no timer.")
    updated_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="+"
    )

    class Meta:
        verbose_name = "platform settings"
        verbose_name_plural = "platform settings"

    def save(self, *args, **kwargs):
        self.pk = 1
        super().save(*args, **kwargs)

    @classmethod
    def load(cls):
        obj, _ = cls.objects.get_or_create(
            pk=1, defaults={"commission_percent": Decimal(settings.KAAMNOW["DEFAULT_COMMISSION_PERCENT"])}
        )
        return obj

    def __str__(self):
        return f"Commission {self.commission_percent}%"


class Commission(TimeStampedModel):
    """Platform commission computed once, when a booking completes."""

    class Status(models.TextChoices):
        PENDING = "pending", "Pending collection"
        COLLECTED = "collected", "Collected"
        WAIVED = "waived", "Waived"

    booking = models.OneToOneField("jobs.Booking", on_delete=models.PROTECT, related_name="commission")
    worker = models.ForeignKey("accounts.WorkerProfile", on_delete=models.PROTECT, related_name="commissions")
    gross_amount = models.DecimalField(max_digits=12, decimal_places=2)
    rate_percent = models.DecimalField(max_digits=5, decimal_places=2)
    commission_amount = models.DecimalField(max_digits=12, decimal_places=2)
    worker_earning = models.DecimalField(max_digits=12, decimal_places=2)
    status = models.CharField(max_length=10, choices=Status.choices, default=Status.PENDING, db_index=True)
    discount_amount = models.DecimalField(
        max_digits=12, decimal_places=2, default=Decimal("0.00"),
        help_text="Discount the customer got (paid by KaamNow). With cash the worker received that much less, "
        "so it is taken off the commission they owe.",
    )
    paid_via = models.CharField(
        max_length=10, blank=True, default="",
        help_text="How the customer paid (cash: the worker holds the money; online: the platform does). "
        "Empty until the payment is confirmed.",
    )
    payment_assumed = models.BooleanField(
        default=False,
        help_text="No payment was confirmed within 24 hours, so the commission was counted as for a cash job.",
    )
    not_paid_report = models.OneToOneField(
        "support.Complaint", on_delete=models.SET_NULL, null=True, blank=True, related_name="held_commission",
        help_text="The worker says the customer did not pay. The commission is not counted unless this is rejected.",
    )
    settlement = models.ForeignKey(
        "billing.WorkerSettlement", on_delete=models.PROTECT, null=True, blank=True, related_name="commissions",
        help_text="The payout or commission payment that settles this booking's money with the worker.",
    )

    class Meta:
        ordering = ["-created_at"]
        constraints = [
            models.CheckConstraint(
                condition=Q(commission_amount__gte=0) & Q(worker_earning__gte=0), name="commission_non_negative"
            ),
        ]

    def __str__(self):
        return f"Commission Rs.{self.commission_amount} on booking #{self.booking_id}"


class Payment(TimeStampedModel):
    class Purpose(models.TextChoices):
        BOOKING = "booking", "Booking"
        SUBSCRIPTION = "subscription", "Worker subscription"
        FEATURED_LISTING = "featured_listing", "Featured listing"
        COMMISSION = "commission", "Commission owed by a worker"
        CANCELLATION_FEE = "cancellation_fee", "Late cancellation fee"
        TIP = "tip", "Tip for a worker"
        MEMBERSHIP = "membership", "Customer membership"

    class Method(models.TextChoices):
        CASH = "cash", "Cash"
        JAZZCASH = "jazzcash", "JazzCash"
        EASYPAISA = "easypaisa", "Easypaisa"
        BUSINESS = "business", "Business account"

    class Status(models.TextChoices):
        PENDING = "pending", "Awaiting confirmation"
        COMPLETED = "completed", "Completed"
        FAILED = "failed", "Failed"
        DISPUTED = "disputed", "Disputed"
        EXPIRED = "expired", "Expired"
        REFUNDED = "refunded", "Refunded"

    ONLINE_METHODS = (Method.JAZZCASH, Method.EASYPAISA)
    # KaamNow holds the money (and owes the worker their share): online payments, and business
    # jobs, which the business pays on its monthly bill.
    PLATFORM_HELD_METHODS = (Method.JAZZCASH, Method.EASYPAISA, Method.BUSINESS)

    purpose = models.CharField(max_length=20, choices=Purpose.choices, default=Purpose.BOOKING, db_index=True)
    booking = models.ForeignKey(
        "jobs.Booking", on_delete=models.PROTECT, related_name="payments", null=True, blank=True
    )
    payer = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.PROTECT, related_name="payments")
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    method = models.CharField(max_length=10, choices=Method.choices, default=Method.CASH)
    status = models.CharField(max_length=10, choices=Status.choices, default=Status.PENDING, db_index=True)
    reference = models.CharField(max_length=64, unique=True)
    gateway_transaction_id = models.CharField(max_length=100, blank=True)
    gateway_response = models.JSONField(default=dict, blank=True, help_text="Verified gateway callback data.")
    failure_reason = models.CharField(max_length=255, blank=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    confirmed_at = models.DateTimeField(null=True, blank=True)
    confirmed_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="+"
    )
    refunded_amount = models.DecimalField(
        max_digits=12, decimal_places=2, default=Decimal("0.00"), help_text="Total refunded to the payer so far."
    )
    discount_amount = models.DecimalField(
        max_digits=12, decimal_places=2, default=Decimal("0.00"),
        help_text="Promo code and credit taken off the booking total; KaamNow pays it. amount = total - discount.",
    )
    member_discount = models.DecimalField(
        max_digits=12, decimal_places=2, default=Decimal("0.00"),
        help_text="The part of discount_amount that came from the customer's membership.",
    )

    class Meta:
        ordering = ["-created_at"]
        constraints = [
            models.CheckConstraint(
                condition=Q(refunded_amount__gte=0) & Q(refunded_amount__lte=models.F("amount")),
                name="payment_refund_within_amount",
            ),
            # At most one live (pending or completed) payment per booking.
            models.UniqueConstraint(
                fields=["booking"], condition=Q(status__in=["pending", "completed"]),
                name="one_live_payment_per_booking",
            ),
            models.CheckConstraint(condition=Q(amount__gt=0), name="payment_amount_positive"),
            models.CheckConstraint(
                condition=~Q(purpose="booking") | Q(booking__isnull=False), name="booking_payment_has_booking"
            ),
        ]

    @property
    def is_online(self):
        return self.method in self.ONLINE_METHODS

    @property
    def platform_held(self):
        return self.method in self.PLATFORM_HELD_METHODS

    def __str__(self):
        return f"Payment {self.reference} Rs.{self.amount} ({self.status})"


class LedgerEntry(models.Model):
    """Append-only money ledger. Every completed payment produces balanced entries."""

    class EntryType(models.TextChoices):
        CUSTOMER_PAYMENT = "customer_payment", "Customer payment"
        PLATFORM_COMMISSION = "platform_commission", "Platform commission"
        WORKER_EARNING = "worker_earning", "Worker earning"
        EMERGENCY_FEE = "emergency_fee", "Emergency fee"
        SUBSCRIPTION_REVENUE = "subscription_revenue", "Subscription revenue"
        FEATURED_REVENUE = "featured_revenue", "Featured listing revenue"
        WORKER_PAYOUT = "worker_payout", "Payout to worker"
        COMMISSION_SETTLEMENT = "commission_settlement", "Cash commission settled"
        CUSTOMER_REFUND = "customer_refund", "Refund to customer"
        PROMO_DISCOUNT = "promo_discount", "Promo and credit discount"
        CANCELLATION_FEE = "cancellation_fee", "Late cancellation fee paid by a customer"
        TIP = "tip", "Tip for a worker (no commission)"
        PARTS = "parts", "Parts and materials (no commission)"
        MEMBERSHIP_REVENUE = "membership_revenue", "Customer membership revenue"

    payment = models.ForeignKey(
        Payment, on_delete=models.PROTECT, related_name="ledger_entries", null=True, blank=True
    )
    settlement = models.ForeignKey(
        "billing.WorkerSettlement", on_delete=models.PROTECT, null=True, blank=True, related_name="ledger_entries"
    )
    refund = models.ForeignKey(
        "billing.Refund", on_delete=models.PROTECT, null=True, blank=True, related_name="ledger_entries"
    )
    booking = models.ForeignKey(
        "jobs.Booking", on_delete=models.PROTECT, related_name="ledger_entries", null=True, blank=True
    )
    worker = models.ForeignKey(
        "accounts.WorkerProfile", on_delete=models.PROTECT, null=True, blank=True, related_name="ledger_entries"
    )
    entry_type = models.CharField(max_length=30, choices=EntryType.choices)
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    description = models.CharField(max_length=255, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ["created_at", "id"]
        verbose_name_plural = "ledger entries"
        constraints = [
            models.UniqueConstraint(fields=["payment", "entry_type"], condition=Q(refund__isnull=True),
                                    name="unique_ledger_entry_per_payment_type"),
            models.UniqueConstraint(fields=["refund", "entry_type"], name="unique_ledger_entry_per_refund_type"),
            models.UniqueConstraint(fields=["settlement", "entry_type"], name="unique_ledger_entry_per_settlement_type"),
            models.CheckConstraint(
                condition=Q(payment__isnull=False) | Q(settlement__isnull=False) | Q(refund__isnull=False),
                name="ledger_entry_has_source"
            ),
        ]


class SubscriptionPlan(TimeStampedModel):
    """Monthly worker plans with admin-configurable price, duration and benefits."""

    name = models.CharField(max_length=60, unique=True)
    slug = models.SlugField(max_length=60, unique=True)
    description = models.TextField(blank=True)
    price = models.DecimalField(max_digits=10, decimal_places=2, validators=[MinValueValidator(Decimal("0"))])
    duration_days = models.PositiveSmallIntegerField(default=30, validators=[MinValueValidator(1)])
    # Enforced benefits
    commission_percent = models.DecimalField(
        max_digits=5, decimal_places=2, null=True, blank=True,
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("50"))],
        help_text="Overrides the platform commission for subscribers. Blank = platform default.",
    )
    daily_offer_limit = models.PositiveSmallIntegerField(
        null=True, blank=True, help_text="Max offers per day. Blank = unlimited."
    )
    # Display-only benefit bullet points for the app.
    benefits = models.JSONField(default=list, blank=True)
    badge = models.CharField(max_length=30, blank=True, help_text="e.g. 'PRO' shown on the worker card.")
    is_default = models.BooleanField(default=False, help_text="Plan applied to workers without a subscription.")
    is_active = models.BooleanField(default=True)
    sort_order = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["sort_order", "price"]
        constraints = [
            models.UniqueConstraint(fields=["is_default"], condition=Q(is_default=True), name="single_default_plan"),
        ]

    def __str__(self):
        return f"{self.name} (Rs. {self.price})"

    @property
    def is_free(self):
        return self.price == 0


class WorkerSubscription(TimeStampedModel):
    class Status(models.TextChoices):
        PENDING_PAYMENT = "pending_payment", "Awaiting payment"
        ACTIVE = "active", "Active"
        EXPIRED = "expired", "Expired"
        CANCELLED = "cancelled", "Cancelled"

    worker = models.ForeignKey("accounts.WorkerProfile", on_delete=models.CASCADE, related_name="subscriptions")
    plan = models.ForeignKey(SubscriptionPlan, on_delete=models.PROTECT, related_name="subscriptions")
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PENDING_PAYMENT, db_index=True)
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    starts_at = models.DateTimeField(null=True, blank=True)
    ends_at = models.DateTimeField(null=True, blank=True)
    payment = models.OneToOneField(
        Payment, on_delete=models.PROTECT, null=True, blank=True, related_name="subscription"
    )
    activated_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="+",
        help_text="Set when an admin activates the plan manually.",
    )

    class Meta:
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["worker"], condition=Q(status="active"), name="one_active_subscription_per_worker"
            ),
        ]

    def __str__(self):
        return f"{self.worker} - {self.plan.name} ({self.status})"


class FeaturedPlan(TimeStampedModel):
    """Pricing for sponsored placement in a category's search results."""

    name = models.CharField(max_length=60, unique=True)
    duration_days = models.PositiveSmallIntegerField(validators=[MinValueValidator(1)])
    price = models.DecimalField(max_digits=10, decimal_places=2, validators=[MinValueValidator(Decimal("1"))])
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ["duration_days"]

    def __str__(self):
        return f"{self.name} ({self.duration_days} days, Rs. {self.price})"


class FeaturedListing(TimeStampedModel):
    class Status(models.TextChoices):
        PENDING_PAYMENT = "pending_payment", "Awaiting payment"
        ACTIVE = "active", "Active"
        EXPIRED = "expired", "Expired"
        CANCELLED = "cancelled", "Cancelled"

    worker = models.ForeignKey("accounts.WorkerProfile", on_delete=models.CASCADE, related_name="featured_listings")
    category = models.ForeignKey("catalog.ServiceCategory", on_delete=models.PROTECT, related_name="featured_listings")
    plan = models.ForeignKey(FeaturedPlan, on_delete=models.PROTECT, related_name="listings")
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PENDING_PAYMENT, db_index=True)
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    starts_at = models.DateTimeField(null=True, blank=True)
    ends_at = models.DateTimeField(null=True, blank=True)
    payment = models.OneToOneField(
        Payment, on_delete=models.PROTECT, null=True, blank=True, related_name="featured_listing"
    )

    class Meta:
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["category", "status", "ends_at"])]
        constraints = [
            models.UniqueConstraint(
                fields=["worker", "category"], condition=Q(status="active"), name="one_active_feature_per_category"
            ),
        ]

    def __str__(self):
        return f"Featured {self.worker} in {self.category} ({self.status})"


class WorkerSettlement(TimeStampedModel):
    """Settles booking money between the platform and a worker.

    Online payments leave the worker's share with the platform; cash payments leave the platform's
    commission with the worker. A settlement nets the two for a set of bookings (their commissions
    point here) and moves the difference one way:

    - payout: the platform owes the worker; the worker asks, an admin sends the money and marks it paid.
    - collection: the worker owes commission; they pay it online, or an admin records cash or a transfer.
    """

    class Kind(models.TextChoices):
        PAYOUT = "payout", "Payout to worker"
        COLLECTION = "collection", "Commission paid by worker"

    class Status(models.TextChoices):
        REQUESTED = "requested", "Open"
        COMPLETED = "completed", "Completed"
        REJECTED = "rejected", "Rejected"
        CANCELLED = "cancelled", "Cancelled"
        FAILED = "failed", "Payment failed"

    class Method(models.TextChoices):
        JAZZCASH = "jazzcash", "JazzCash"
        EASYPAISA = "easypaisa", "Easypaisa"
        BANK = "bank", "Bank transfer"
        CASH = "cash", "Cash"

    worker = models.ForeignKey("accounts.WorkerProfile", on_delete=models.PROTECT, related_name="settlements")
    kind = models.CharField(max_length=10, choices=Kind.choices, db_index=True)
    status = models.CharField(max_length=10, choices=Status.choices, default=Status.REQUESTED, db_index=True)
    amount = models.DecimalField(max_digits=12, decimal_places=2, help_text="The money that moves.")
    earnings_amount = models.DecimalField(
        max_digits=12, decimal_places=2, default=Decimal("0.00"), help_text="Worker's share of online payments included."
    )
    commission_amount = models.DecimalField(
        max_digits=12, decimal_places=2, default=Decimal("0.00"), help_text="Cash commission included."
    )
    method = models.CharField(max_length=10, choices=Method.choices)
    account_title = models.CharField(max_length=100, blank=True)
    account_number = models.CharField(max_length=34, blank=True, help_text="Mobile wallet number or IBAN.")
    reference = models.CharField(max_length=100, blank=True, help_text="Transfer or receipt reference.")
    note = models.CharField(max_length=255, blank=True, help_text="Reason when rejected; admin note.")
    payment = models.OneToOneField(
        Payment, on_delete=models.PROTECT, null=True, blank=True, related_name="settlement"
    )
    processed_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="+"
    )
    processed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["worker"], condition=Q(status="requested"), name="one_open_settlement_per_worker"
            ),
            models.CheckConstraint(condition=Q(amount__gt=0), name="settlement_amount_positive"),
        ]

    def __str__(self):
        return f"{self.get_kind_display()} Rs.{self.amount} for {self.worker} ({self.status})"


class Refund(TimeStampedModel):
    """Money returned to a customer, recorded by an admin after sending it (through the gateway's
    merchant portal, a bank transfer or cash). Part of it can be charged to the worker."""

    class Method(models.TextChoices):
        GATEWAY = "gateway", "Back through JazzCash / Easypaisa"
        BANK = "bank", "Bank transfer"
        CASH = "cash", "Cash"

    payment = models.ForeignKey(Payment, on_delete=models.PROTECT, related_name="refunds")
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    worker_share = models.DecimalField(
        max_digits=12, decimal_places=2, default=Decimal("0.00"),
        help_text="Part of the refund taken from the worker's earnings; KaamNow pays the rest.",
    )
    method = models.CharField(max_length=10, choices=Method.choices)
    reason = models.CharField(max_length=255)
    reference = models.CharField(max_length=100, help_text="Refund transaction ID or receipt number.")
    complaint = models.ForeignKey(
        "support.Complaint", on_delete=models.SET_NULL, null=True, blank=True, related_name="refunds"
    )
    created_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.PROTECT, related_name="+")

    class Meta:
        ordering = ["-created_at"]
        constraints = [
            models.CheckConstraint(condition=Q(amount__gt=0), name="refund_amount_positive"),
            models.CheckConstraint(
                condition=Q(worker_share__gte=0) & Q(worker_share__lte=models.F("amount")),
                name="refund_worker_share_within_amount",
            ),
        ]

    def __str__(self):
        return f"Refund Rs.{self.amount} on payment {self.payment_id}"


class WorkerAdjustment(TimeStampedModel):
    """A one-off change to a worker's wallet, e.g. their share of a customer refund (negative:
    the worker owes it). Settled with the next payout or commission payment, like a booking."""

    worker = models.ForeignKey("accounts.WorkerProfile", on_delete=models.PROTECT, related_name="adjustments")
    amount = models.DecimalField(max_digits=12, decimal_places=2, help_text="Positive: owed to the worker.")
    reason = models.CharField(max_length=255)
    refund = models.OneToOneField(Refund, on_delete=models.PROTECT, null=True, blank=True, related_name="adjustment")
    settlement = models.ForeignKey(
        WorkerSettlement, on_delete=models.PROTECT, null=True, blank=True, related_name="adjustments"
    )

    class Meta:
        ordering = ["-created_at"]
        constraints = [models.CheckConstraint(condition=~Q(amount=0), name="adjustment_not_zero")]

    def __str__(self):
        return f"Adjustment Rs.{self.amount} for {self.worker}"
