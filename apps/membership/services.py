"""Customer membership: a monthly plan with a discount on every job, the emergency fee covered and
priority with workers. KaamNow pays the discount (like a promo code), so the worker's share is unchanged."""
from datetime import timedelta
from decimal import ROUND_HALF_UP, Decimal

from django.db import transaction
from django.utils import timezone
from django.utils.translation import gettext as _

from apps.common.exceptions import BusinessRuleError, ConflictError
from apps.common.i18n import money, t
from apps.notifications.models import Notification
from apps.notifications.services import notify

from .models import CustomerMembership

CENT = Decimal("0.01")
ZERO = Decimal("0.00")
REMIND_DAYS = 3  # "your membership ends soon" this many days before it ends


def active_membership(user):
    if user is None or not getattr(user, "is_authenticated", False):
        return None
    return (
        CustomerMembership.objects.select_related("plan")
        .filter(customer=user, status=CustomerMembership.Status.ACTIVE, ends_at__gt=timezone.now())
        .first()
    )


def member_discount(booking, user):
    """What the customer's membership takes off this booking: a share of the job price (capped per
    job) plus the emergency fee when the plan covers it."""
    membership = active_membership(user)
    if membership is None or booking.customer_id != user.pk:
        return ZERO, None
    plan = membership.plan
    base = booking.total_amount - booking.emergency_fee
    amount = (base * plan.discount_percent / 100).quantize(CENT, ROUND_HALF_UP)
    if plan.max_discount_per_job is not None:
        amount = min(amount, plan.max_discount_per_job)
    if plan.covers_emergency_fee:
        amount += booking.emergency_fee
    return min(amount, booking.total_amount), membership


def has_priority(user):
    m = active_membership(user)
    return bool(m and m.plan.priority)


@transaction.atomic
def buy(customer, plan, method):
    """Starts buying (or renewing) a plan. It becomes active once the gateway confirms the payment."""
    from apps.billing.models import Payment
    from apps.billing.services import _create_payment, _require_online

    if customer.role != customer.Role.CUSTOMER:
        raise BusinessRuleError(_("Memberships are for customer accounts."), status_code=403)
    if not plan.is_active:
        raise BusinessRuleError(_("This plan is not available."))
    current = active_membership(customer)
    if current and current.plan_id != plan.pk:
        raise ConflictError(
            _("You already have the %(plan)s plan until %(date)s. You can change plans after it ends.")
            % {"plan": current.plan.display_name, "date": timezone.localtime(current.ends_at).strftime("%d %b %Y")},
            code="membership_active")
    _require_online(method)
    CustomerMembership.objects.filter(customer=customer, status=CustomerMembership.Status.PENDING_PAYMENT).update(
        status=CustomerMembership.Status.CANCELLED, updated_at=timezone.now())
    payment, checkout = _create_payment(purpose=Payment.Purpose.MEMBERSHIP, payer=customer, amount=plan.price,
                                        method=method)
    membership = CustomerMembership.objects.create(customer=customer, plan=plan, amount=plan.price, payment=payment)
    return membership, checkout


def activate(membership, activated_by=None):
    """Makes a paid membership active. Renewing the same plan adds the time on top of what is left."""
    membership = CustomerMembership.objects.select_for_update().select_related("plan", "customer").get(pk=membership.pk)
    if membership.status == CustomerMembership.Status.ACTIVE:
        return membership
    now = timezone.now()
    start = now
    current = (
        CustomerMembership.objects.select_for_update()
        .filter(customer=membership.customer, status=CustomerMembership.Status.ACTIVE)
        .exclude(pk=membership.pk)
        .first()
    )
    if current:
        if current.plan_id == membership.plan_id and current.ends_at and current.ends_at > now:
            start = current.ends_at
        current.status = CustomerMembership.Status.EXPIRED
        current.save(update_fields=["status", "updated_at"])
    membership.status = CustomerMembership.Status.ACTIVE
    membership.starts_at = now
    membership.ends_at = start + timedelta(days=membership.plan.duration_days)
    membership.activated_by = activated_by
    membership.save(update_fields=["status", "starts_at", "ends_at", "activated_by", "updated_at"])
    notify(membership.customer, Notification.Type.SUBSCRIPTION,
           t("{plan} membership active", plan=membership.plan.display_name),
           t("Your membership is active until {date}. Your discount is taken off when you pay for a job.",
             date=timezone.localtime(membership.ends_at).strftime("%d %b %Y")),
           {"membership_id": membership.pk})
    return membership


def on_payment_completed(payment):
    """Called by billing inside the payment's transaction."""
    from apps.billing.models import LedgerEntry

    membership = CustomerMembership.objects.filter(payment=payment).select_related("plan").first()
    if membership is None:
        return None
    LedgerEntry.objects.create(payment=payment, amount=payment.amount,
                               entry_type=LedgerEntry.EntryType.MEMBERSHIP_REVENUE,
                               description=f"Customer membership: {membership.plan.name}")
    return activate(membership)


@transaction.atomic
def admin_activate(membership, admin_user):
    """An admin activates a membership paid another way (e.g. at the office)."""
    from apps.billing.models import Payment

    membership = CustomerMembership.objects.select_for_update().get(pk=membership.pk)
    if membership.status != CustomerMembership.Status.PENDING_PAYMENT:
        raise ConflictError(_("This membership is not waiting for payment."))
    if membership.payment_id:
        payment = Payment.objects.select_for_update().get(pk=membership.payment_id)
        if payment.status == Payment.Status.PENDING:
            payment.status = Payment.Status.FAILED
            payment.failure_reason = "Closed: membership activated by an admin."
            payment.save(update_fields=["status", "failure_reason", "updated_at"])
    return activate(membership, activated_by=admin_user)


def expire_and_remind():
    """Ends memberships whose time is up, and reminds members a few days before."""
    now = timezone.now()
    ended = list(CustomerMembership.objects.select_related("plan", "customer").filter(
        status=CustomerMembership.Status.ACTIVE, ends_at__lte=now))
    for m in ended:
        m.status = CustomerMembership.Status.EXPIRED
        m.save(update_fields=["status", "updated_at"])
        notify(m.customer, Notification.Type.SUBSCRIPTION, t("Your membership has ended"),
               t("Renew {plan} in the app to keep your discount.", plan=m.plan.display_name),
               {"membership_id": m.pk})
    soon = CustomerMembership.objects.select_related("plan", "customer").filter(
        status=CustomerMembership.Status.ACTIVE, reminded_at__isnull=True, ends_at__gt=now,
        ends_at__lte=now + timedelta(days=REMIND_DAYS))
    reminded = 0
    for m in soon:
        m.reminded_at = now
        m.save(update_fields=["reminded_at", "updated_at"])
        notify(m.customer, Notification.Type.SUBSCRIPTION, t("Your membership ends soon"),
               t("{plan} ends on {date}. Renew it to keep your discount: {price} for {days} more days.",
                 plan=m.plan.display_name, date=timezone.localtime(m.ends_at).strftime("%d %b %Y"),
                 price=money(m.plan.price), days=m.plan.duration_days),
               {"membership_id": m.pk})
        reminded += 1
    return {"expired": len(ended), "reminded": reminded}
