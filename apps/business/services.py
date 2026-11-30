"""Business accounts: staff book jobs under the company, and approved businesses pay on a monthly bill."""
from datetime import timedelta
from decimal import Decimal

from django.db import IntegrityError, transaction
from django.db.models import Sum
from django.utils import timezone
from django.utils.translation import gettext as _
from rest_framework import status as http_status

from apps.common.exceptions import BusinessRuleError, ConflictError
from apps.common.i18n import money, t
from apps.notifications.models import Notification
from apps.notifications.services import notify

from .models import BusinessAccount, BusinessAddress, BusinessInvoice, BusinessMember

MAX_MEMBERS = 50
MAX_ADDRESSES = 30
PAYMENT_DAYS = 15  # a bill is due this many days after it is made


def membership(user):
    return BusinessMember.objects.select_related("business").filter(user=user).first()


def require_member(user, manage=False):
    m = membership(user)
    if m is None:
        raise BusinessRuleError(_("You are not part of a business account."), code="not_in_business",
                                status_code=http_status.HTTP_404_NOT_FOUND)
    if manage and not m.can_manage:
        raise BusinessRuleError(_("Only the owner or a manager can do this."), code="not_business_manager",
                                status_code=http_status.HTTP_403_FORBIDDEN)
    return m


@transaction.atomic
def create(owner, **fields):
    from apps.accounts.models import User

    if owner.role != User.Role.CUSTOMER:
        raise BusinessRuleError(_("Only customer accounts can open a business account."))
    if membership(owner) is not None:
        raise ConflictError(_("You are already part of a business account."))
    business = BusinessAccount.objects.create(owner=owner, **fields)
    BusinessMember.objects.create(business=business, user=owner, role=BusinessMember.Role.OWNER, added_by=owner)
    for admin in User.objects.filter(is_staff=True, is_active=True):
        notify(admin, Notification.Type.SYSTEM, t("New business account"),
               t("{name} asked for a business account. Review it under Businesses.", name=business.name),
               {"business_id": business.pk})
    return business


@transaction.atomic
def add_member(manager_user, phone, role):
    from apps.accounts.models import User

    m = require_member(manager_user, manage=True)
    if role == BusinessMember.Role.OWNER:
        raise BusinessRuleError(_("A business has one owner."))
    if role == BusinessMember.Role.MANAGER and m.role != BusinessMember.Role.OWNER:
        raise BusinessRuleError(_("Only the owner can add managers."), status_code=http_status.HTTP_403_FORBIDDEN)
    if m.business.members.count() >= MAX_MEMBERS:
        raise BusinessRuleError(_("A business can have up to %(n)d people.") % {"n": MAX_MEMBERS})
    user = User.objects.filter(phone=phone, role=User.Role.CUSTOMER, is_active=True).first()
    if user is None:
        raise BusinessRuleError(
            _("No customer account has this number. Ask them to sign up in the KaamNow app first."),
            code="user_not_found")
    try:
        with transaction.atomic():
            member = BusinessMember.objects.create(business=m.business, user=user, role=role, added_by=manager_user)
    except IntegrityError:
        raise ConflictError(_("This person is already part of a business account.")) from None
    notify(user, Notification.Type.SYSTEM, t("You were added to {name}", name=m.business.name),
           t("You can now book jobs for {name} in the app.", name=m.business.name), {"business_id": m.business.pk})
    return member


def remove_member(manager_user, member):
    m = require_member(manager_user, manage=True)
    if member.business_id != m.business_id:
        raise BusinessRuleError(_("Not found."), status_code=http_status.HTTP_404_NOT_FOUND)
    if member.role == BusinessMember.Role.OWNER:
        raise BusinessRuleError(_("The owner cannot be removed."))
    if member.role == BusinessMember.Role.MANAGER and m.role != BusinessMember.Role.OWNER:
        raise BusinessRuleError(_("Only the owner can remove managers."), status_code=http_status.HTTP_403_FORBIDDEN)
    member.delete()


def leave(user):
    m = require_member(user)
    if m.role == BusinessMember.Role.OWNER:
        raise BusinessRuleError(_("The owner cannot leave the business."))
    m.delete()


def add_address(manager_user, **fields):
    m = require_member(manager_user, manage=True)
    if m.business.addresses.count() >= MAX_ADDRESSES:
        raise BusinessRuleError(_("A business can save up to %(n)d addresses.") % {"n": MAX_ADDRESSES})
    return BusinessAddress.objects.create(business=m.business, **fields)


# ---------------------------------------------------------------------------
# Booking for the business
# ---------------------------------------------------------------------------
def business_for_new_job(user, address_id=None):
    """The business a new job is booked for, and the chosen business address (or None)."""
    m = require_member(user)
    if not m.business.is_active:
        raise BusinessRuleError(_("Your business account is not active yet."), code="business_not_active")
    address = None
    if address_id is not None:
        address = BusinessAddress.objects.filter(pk=address_id, business=m.business).first()
        if address is None:
            raise BusinessRuleError(_("This business address was not found."))
    return m.business, address


def unbilled_payments(business):
    from apps.billing.models import Payment

    return Payment.objects.filter(
        method=Payment.Method.BUSINESS, status=Payment.Status.COMPLETED, booking__request__business=business,
    ).exclude(business_invoices__isnull=False)


def balance(business):
    """What the business owes: jobs not billed yet, and bills not paid yet."""
    unbilled = unbilled_payments(business).aggregate(s=Sum("amount"))["s"] or Decimal("0")
    unpaid = business.invoices.filter(status=BusinessInvoice.Status.OPEN).aggregate(s=Sum("amount"))["s"] or Decimal("0")
    return {"unbilled": unbilled, "unpaid": unpaid, "total": unbilled + unpaid}


def check_can_charge(booking, payer):
    """A completed business job can go on the monthly bill."""
    business = booking.request.business
    if business is None:
        raise BusinessRuleError(_("This job was not booked for a business."), code="not_business_job")
    m = membership(payer)
    if m is None or m.business_id != business.pk:
        raise BusinessRuleError(_("You are not part of this business account."), status_code=http_status.HTTP_403_FORBIDDEN)
    if not business.is_active or not business.monthly_billing:
        raise BusinessRuleError(_("Monthly billing is not switched on for your business. Pay the worker directly."),
                                code="monthly_billing_off")
    BusinessAccount.objects.select_for_update().get(pk=business.pk)  # one charge at a time per business
    if balance(business)["total"] + booking.total_amount > business.credit_limit:
        raise ConflictError(
            _("This would take your business over its limit of %(limit)s. Pay your open bills or pay the worker "
              "directly.") % {"limit": money(business.credit_limit)},
            code="business_credit_limit")


# ---------------------------------------------------------------------------
# Monthly bills (admins)
# ---------------------------------------------------------------------------
def _number(business):
    return f"KNB-{business.pk}-{timezone.localdate():%Y%m}-{business.invoices.count() + 1}"


@transaction.atomic
def make_invoice(business, admin_user, period_end=None):
    BusinessAccount.objects.select_for_update().get(pk=business.pk)
    period_end = period_end or timezone.localdate()
    payments = list(unbilled_payments(business).filter(confirmed_at__date__lte=period_end).select_related("booking"))
    if not payments:
        raise BusinessRuleError(_("There are no jobs to bill."), code="nothing_to_bill")
    invoice = BusinessInvoice.objects.create(
        business=business, number=_number(business), period_end=period_end,
        amount=sum((p.amount for p in payments), Decimal("0")), jobs_count=len(payments),
        due_date=timezone.localdate() + timedelta(days=PAYMENT_DAYS), created_by=admin_user,
    )
    invoice.payments.set(payments)
    for m in business.members.filter(role__in=[BusinessMember.Role.OWNER, BusinessMember.Role.MANAGER]):
        notify(m.user, Notification.Type.PAYMENT, t("Your monthly bill is ready"),
               t("Bill {number}: {amount} for {jobs} jobs, due by {due}.", number=invoice.number,
                 amount=money(invoice.amount), jobs=invoice.jobs_count, due=invoice.due_date.strftime("%d %b %Y")),
               {"business_id": business.pk, "invoice_id": invoice.pk})
    return invoice


@transaction.atomic
def mark_paid(invoice, admin_user, reference):
    invoice = BusinessInvoice.objects.select_for_update().get(pk=invoice.pk)
    if invoice.status == BusinessInvoice.Status.PAID:
        raise ConflictError(_("This bill is already paid."))
    invoice.status = BusinessInvoice.Status.PAID
    invoice.paid_at = timezone.now()
    invoice.paid_reference = reference.strip()
    invoice.save(update_fields=["status", "paid_at", "paid_reference", "updated_at"])
    for m in invoice.business.members.filter(role=BusinessMember.Role.OWNER):
        notify(m.user, Notification.Type.PAYMENT, t("Bill paid"),
               t("Thank you. Bill {number} for {amount} is marked as paid.", number=invoice.number,
                 amount=money(invoice.amount)), {"business_id": invoice.business_id, "invoice_id": invoice.pk})
    return invoice


def set_status(business, admin_user, status, note=""):
    business.status = status
    business.admin_note = note.strip() if status == BusinessAccount.Status.SUSPENDED else ""
    business.save(update_fields=["status", "admin_note", "updated_at"])
    title = {
        BusinessAccount.Status.ACTIVE: t("Your business account is active"),
        BusinessAccount.Status.SUSPENDED: t("Your business account is suspended"),
    }.get(status)
    if title:
        notify(business.owner, Notification.Type.SYSTEM, title,
               business.admin_note or t("Your staff can now book jobs for {name}.", name=business.name),
               {"business_id": business.pk})
    return business
