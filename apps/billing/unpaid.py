"""The commission on finished jobs nobody recorded a payment for.

Every completed job owes the commission. Usually it is counted when the payment is confirmed. When no
payment is confirmed within ``COMMISSION_WAIT`` of the job, KaamNow assumes the worker was paid in cash
and counts it anyway, so it cannot be avoided by never confirming the cash.

A worker who really was not paid says so on the booking (``report_not_paid``). That opens a complaint and
the commission is not counted while it is open. When an admin rejects the complaint it is counted; when
they resolve it, it stays off until a payment is confirmed.

The 24 hours are promised in the terms (app/lib/legal), so change both together.
"""

from datetime import timedelta

from django.db import transaction
from django.db.models import Exists, OuterRef, Q
from django.utils import timezone
from django.utils.translation import gettext as _

from apps.common.exceptions import BusinessRuleError, ConflictError
from apps.common.i18n import money, t
from apps.notifications.models import Notification
from apps.notifications.services import notify
from apps.support.models import Complaint

from .models import Commission, Payment

COMMISSION_WAIT = timedelta(hours=24)


def _money_on_its_way():
    """An online payment still in progress, or one KaamNow is checking."""
    return Payment.objects.filter(booking=OuterRef("booking"), purpose=Payment.Purpose.BOOKING).filter(
        Q(status=Payment.Status.DISPUTED)
        | Q(status=Payment.Status.PENDING, method__in=Payment.ONLINE_METHODS, expires_at__gt=timezone.now())
    )


def uncounted():
    """Commissions still to be counted, leaving out jobs the worker reported as not paid."""
    return Commission.objects.filter(
        Q(not_paid_report__isnull=True) | Q(not_paid_report__status=Complaint.Status.REJECTED),
        status=Commission.Status.PENDING, paid_via="",
    )


def charge_finished_jobs(now=None):
    """Counts the commission of jobs that finished more than 24 hours ago as if they were paid in cash."""
    cutoff = (now or timezone.now()) - COMMISSION_WAIT
    due = uncounted().filter(
        ~Exists(_money_on_its_way()), booking__completed_at__lte=cutoff, worker__user__deleted_at__isnull=True,
    )
    count = 0
    for pk in list(due.values_list("pk", flat=True)):
        with transaction.atomic():
            commission = (
                due.select_for_update(of=("self",)).select_related("worker__user").filter(pk=pk).first()
            )
            if commission is None:  # paid or reported in the meantime
                continue
            commission.paid_via = Payment.Method.CASH
            commission.payment_assumed = True
            commission.save(update_fields=["paid_via", "payment_assumed", "updated_at"])
            count += 1
            if commission.commission_amount > 0:
                notify(
                    commission.worker.user, Notification.Type.PAYMENT, t("Commission added"),
                    t("{amount} commission for booking #{id} was added to your wallet. If the customer did not pay "
                      "you, open the booking and tell us.", amount=money(commission.commission_amount),
                      id=commission.booking_id),
                    {"booking_id": commission.booking_id},
                )
    return count


def can_report(commission):
    """Whether the worker can still say they were not paid for this job."""
    return (
        commission.status == Commission.Status.PENDING and commission.settlement_id is None
        and commission.not_paid_report_id is None and (commission.paid_via == "" or commission.payment_assumed)
    )


@transaction.atomic
def report_not_paid(booking, worker_user, note=""):
    if booking.worker.user_id != worker_user.pk:
        raise BusinessRuleError(_("Only the worker of this booking can report this."), status_code=403)
    commission = Commission.objects.select_for_update().filter(booking=booking).first()
    if commission is None:
        raise ConflictError(_("The job is not completed yet."))
    if commission.not_paid_report_id is not None:
        raise ConflictError(_("You already told us about this job."))
    if commission.settlement_id is not None:
        raise ConflictError(_("The commission for this job is already in a wallet payment. Contact support."))
    if not can_report(commission):
        raise ConflictError(_("This booking is already paid."))
    commission.not_paid_report = Complaint.objects.create(
        raised_by=worker_user, against_user=booking.customer, booking=booking, category=Complaint.Category.PAYMENT,
        subject=_("The customer has not paid"),
        description=note.strip() or _("The worker says they were not paid for this job."),
    )
    commission.paid_via = ""
    commission.payment_assumed = False
    commission.save(update_fields=["not_paid_report", "paid_via", "payment_assumed", "updated_at"])
    if booking.customer.deleted_at is None:
        notify(
            booking.customer, Notification.Type.PAYMENT, t("Please pay for your job"),
            t("Your worker says booking #{id} is not paid yet. Pay it, or record the cash you gave.", id=booking.pk),
            {"booking_id": booking.pk},
        )
    return commission


def on_paid(commission):
    """A payment was confirmed: close the worker's report, if one is still open."""
    Complaint.objects.filter(
        pk=commission.not_paid_report_id, status__in=[Complaint.Status.OPEN, Complaint.Status.IN_REVIEW],
    ).update(status=Complaint.Status.RESOLVED, resolution=_("The payment was confirmed."),
             resolved_at=timezone.now(), updated_at=timezone.now())
