from decimal import Decimal

from django.conf import settings
from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models
from django.db.models import Q
from django.utils import translation

from apps.common.models import TimeStampedModel


class MembershipPlan(TimeStampedModel):
    """A monthly plan customers pay for: a discount on every job, the emergency fee covered, and their
    jobs shown first to workers. KaamNow pays the discount, so workers get their full share."""

    name = models.CharField(max_length=60, unique=True)
    name_ur = models.CharField(max_length=60, blank=True)
    description = models.CharField(max_length=255, blank=True)
    description_ur = models.CharField(max_length=255, blank=True)
    price = models.DecimalField(max_digits=10, decimal_places=2, validators=[MinValueValidator(Decimal("1"))])
    duration_days = models.PositiveSmallIntegerField(default=30, validators=[MinValueValidator(1),
                                                                            MaxValueValidator(366)])
    discount_percent = models.DecimalField(
        max_digits=5, decimal_places=2, default=Decimal("0"),
        validators=[MinValueValidator(Decimal("0")), MaxValueValidator(Decimal("50"))],
        help_text="Off the job price (not the emergency fee). KaamNow pays it.")
    max_discount_per_job = models.DecimalField(
        max_digits=10, decimal_places=2, null=True, blank=True, validators=[MinValueValidator(Decimal("0"))],
        help_text="Blank = no cap (the platform's overall discount cap still applies).")
    covers_emergency_fee = models.BooleanField(default=False, help_text="KaamNow pays the emergency fee for members.")
    priority = models.BooleanField(default=False, help_text="Members' new jobs are shown first to workers.")
    is_active = models.BooleanField(default=True)
    sort_order = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["sort_order", "price"]

    def __str__(self):
        return self.name

    @property
    def display_name(self):
        return self.name_ur if (translation.get_language() or "").startswith("ur") and self.name_ur else self.name

    @property
    def display_description(self):
        return self.description_ur if (translation.get_language() or "").startswith("ur") and self.description_ur else self.description


class CustomerMembership(TimeStampedModel):
    class Status(models.TextChoices):
        PENDING_PAYMENT = "pending_payment", "Awaiting payment"
        ACTIVE = "active", "Active"
        EXPIRED = "expired", "Expired"
        CANCELLED = "cancelled", "Cancelled"

    customer = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="memberships")
    plan = models.ForeignKey(MembershipPlan, on_delete=models.PROTECT, related_name="memberships")
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PENDING_PAYMENT, db_index=True)
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    starts_at = models.DateTimeField(null=True, blank=True)
    ends_at = models.DateTimeField(null=True, blank=True)
    payment = models.OneToOneField("billing.Payment", on_delete=models.PROTECT, null=True, blank=True,
                                   related_name="membership")
    activated_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="+",
        help_text="Set when an admin activates the membership by hand (e.g. paid at the office).")
    reminded_at = models.DateTimeField(null=True, blank=True, help_text="When the 'ends soon' reminder was sent.")

    class Meta:
        ordering = ["-created_at"]
        constraints = [
            models.UniqueConstraint(fields=["customer"], condition=Q(status="active"),
                                    name="one_active_membership_per_customer"),
        ]

    def __str__(self):
        return f"{self.customer} · {self.plan} ({self.status})"
