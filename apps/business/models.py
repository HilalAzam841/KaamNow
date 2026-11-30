from decimal import Decimal

from django.conf import settings
from django.core.validators import MinValueValidator
from django.db import models

from apps.common.models import TimeStampedModel
from apps.jobs.models import LAT_VALIDATORS, LNG_VALIDATORS


class BusinessAccount(TimeStampedModel):
    """An office, shop or other company whose staff book jobs under one account."""

    class Status(models.TextChoices):
        PENDING = "pending", "Waiting for KaamNow"
        ACTIVE = "active", "Active"
        SUSPENDED = "suspended", "Suspended"

    name = models.CharField(max_length=120)
    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.PROTECT, related_name="owned_businesses")
    contact_phone = models.CharField(max_length=20, blank=True)
    email = models.EmailField(blank=True, help_text="Where the monthly bill is sent.")
    billing_address = models.CharField(max_length=255, blank=True)
    ntn = models.CharField("NTN", max_length=20, blank=True, help_text="Tax number, printed on the bill.")
    status = models.CharField(max_length=10, choices=Status.choices, default=Status.PENDING, db_index=True)
    monthly_billing = models.BooleanField(
        default=False, help_text="Jobs can be put on a monthly bill instead of being paid one by one.")
    credit_limit = models.DecimalField(
        max_digits=12, decimal_places=2, default=Decimal("50000.00"), validators=[MinValueValidator(Decimal("0"))],
        help_text="The most the business can owe (unbilled jobs plus unpaid bills).")
    admin_note = models.CharField(max_length=255, blank=True, help_text="Why it was suspended; the business sees it.")

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return self.name

    @property
    def is_active(self):
        return self.status == self.Status.ACTIVE


class BusinessMember(TimeStampedModel):
    """A customer account that books for the business. A person belongs to one business at most."""

    class Role(models.TextChoices):
        OWNER = "owner", "Owner"
        MANAGER = "manager", "Manager"
        STAFF = "staff", "Staff"

    business = models.ForeignKey(BusinessAccount, on_delete=models.CASCADE, related_name="members")
    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="business_membership")
    role = models.CharField(max_length=10, choices=Role.choices, default=Role.STAFF)
    added_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True,
                                 related_name="+")

    class Meta:
        ordering = ["created_at"]

    def __str__(self):
        return f"{self.user} ({self.role}) at {self.business}"

    @property
    def can_manage(self):
        """Owners and managers add staff and addresses and see every job and bill."""
        return self.role in (self.Role.OWNER, self.Role.MANAGER)


class BusinessAddress(TimeStampedModel):
    """A branch or site of the business that staff can book a job at."""

    business = models.ForeignKey(BusinessAccount, on_delete=models.CASCADE, related_name="addresses")
    name = models.CharField(max_length=60, help_text="e.g. Head office, Gulberg branch")
    address = models.CharField(max_length=255)
    area = models.CharField(max_length=100, blank=True)
    latitude = models.DecimalField(max_digits=9, decimal_places=6, validators=LAT_VALIDATORS)
    longitude = models.DecimalField(max_digits=9, decimal_places=6, validators=LNG_VALIDATORS)

    class Meta:
        ordering = ["name"]

    def __str__(self):
        return f"{self.business}: {self.name}"


class BusinessInvoice(TimeStampedModel):
    """A monthly bill: every job put on the account since the last bill."""

    class Status(models.TextChoices):
        OPEN = "open", "Waiting for payment"
        PAID = "paid", "Paid"

    business = models.ForeignKey(BusinessAccount, on_delete=models.PROTECT, related_name="invoices")
    number = models.CharField(max_length=30, unique=True)
    period_end = models.DateField(help_text="Jobs paid up to the end of this day are on the bill.")
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    jobs_count = models.PositiveIntegerField(default=0)
    due_date = models.DateField()
    status = models.CharField(max_length=6, choices=Status.choices, default=Status.OPEN, db_index=True)
    paid_at = models.DateTimeField(null=True, blank=True)
    paid_reference = models.CharField(max_length=100, blank=True, help_text="Bank transfer or cheque number.")
    created_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, related_name="+")
    payments = models.ManyToManyField("billing.Payment", related_name="business_invoices", blank=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return self.number
