"""Deleting an account, and erasing later what has to be kept for a while.

The user row stays, because bookings and payments point at it, but everything personal goes at once.
Other people then see "Deleted user". Kept for KaamNow staff only, in DeletedAccount:

- CNIC photos and certificates: 90 days, in case of a late complaint;
- the name and CNIC number the payment records belong to: 6 years.

These times are promised in the privacy policy (app/lib/legal), so change both together.
"""

import logging
from datetime import timedelta

from django.db import transaction
from django.db.models import Q
from django.utils import timezone
from django.utils.translation import gettext as _

from apps.common.exceptions import BusinessRuleError, ConflictError
from apps.common.i18n import money
from apps.dashboard.models import AuditLog
from apps.dashboard.services import audit

from .models import DELETED_NAME, DeletedAccount, PhoneCode, User, WorkerProfile

logger = logging.getLogger(__name__)

DOCUMENTS_KEPT = timedelta(days=90)
IDENTITY_KEPT = timedelta(days=6 * 365 + 2)  # 6 years, with their leap days
# A worker waits this long for a customer to record the payment of a finished job.
UNPAID_JOB_WAIT = timedelta(days=7)


# --------------------------------------------------------------------------
# What must be finished first
# --------------------------------------------------------------------------
def blockers(user):
    """Why the account cannot be deleted yet: a list of {code, message}. Empty when it can be."""
    from apps.billing.models import Payment
    from apps.cancellations.models import CancellationFee
    from apps.guarantee.models import GuaranteeClaim
    from apps.jobs.models import Booking
    from apps.safety.models import SosAlert
    from apps.support.models import Complaint

    found = []

    def block(code, message):
        found.append({"code": code, "message": str(message)})

    mine = Q(customer=user) | Q(worker__user=user)
    bookings = Booking.objects.filter(mine)
    if bookings.filter(status__in=Booking.ACTIVE_STATUSES).exists():
        block("active_booking", _("You have a booking that is not finished. Finish or cancel it first."))
    if GuaranteeClaim.objects.filter(mine, status__in=GuaranteeClaim.OPEN_STATUSES).exists():
        block("open_guarantee", _("You have an open work guarantee claim."))

    settled = Payment.objects.filter(
        purpose=Payment.Purpose.BOOKING, booking__isnull=False,
        status__in=[Payment.Status.PENDING, Payment.Status.COMPLETED, Payment.Status.REFUNDED,
                    Payment.Status.DISPUTED],
    ).values("booking")
    unpaid = Booking.objects.filter(status=Booking.Status.COMPLETED).exclude(pk__in=settled)
    if unpaid.filter(customer=user, worker__user__deleted_at__isnull=True).exists():
        block("unpaid_job", _("You have a finished job that is not marked as paid. Pay it, or record the cash "
                              "you gave."))
    if unpaid.filter(worker__user=user, customer__deleted_at__isnull=True,
                     completed_at__gte=timezone.now() - UNPAID_JOB_WAIT).exists():
        block("unpaid_job", _("A customer has not recorded the payment for a job you finished in the last "
                              "7 days. Ask them to do it, or try again later."))
    payments = Payment.objects.filter(Q(payer=user) | Q(booking__worker__user=user))
    if payments.filter(status=Payment.Status.PENDING, method__in=Payment.ONLINE_METHODS,
                       expires_at__gt=timezone.now()).exists():
        block("payment_in_progress", _("An online payment is still in progress. Try again in 30 minutes."))
    if payments.filter(status=Payment.Status.DISPUTED).exists():
        block("payment_disputed", _("KaamNow is still checking one of your payments."))
    if CancellationFee.objects.filter(customer=user, status=CancellationFee.Status.OWED).exists():
        block("unpaid_fee", _("You have a cancellation fee to pay."))

    worker = getattr(user, "worker_profile", None)
    if worker is not None:
        _worker_blockers(worker, block)

    if Complaint.objects.filter(
        Q(raised_by=user) | Q(against_user=user), status__in=[Complaint.Status.OPEN, Complaint.Status.IN_REVIEW]
    ).exists():
        block("open_complaint", _("KaamNow is still looking at a complaint that involves you."))
    if SosAlert.objects.filter(
        Q(raised_by=user) | Q(booking__customer=user) | Q(booking__worker__user=user)
    ).exclude(status=SosAlert.Status.RESOLVED).exists():
        block("open_sos", _("KaamNow is still handling an SOS alert on one of your jobs."))
    if user.owned_businesses.exists():
        block("business_owner", _("You own a business account. Contact support to close it or give it to "
                                  "someone else."))
    return found


def _worker_blockers(worker, block):
    from apps.billing import wallet
    from apps.billing.models import Payment, WorkerSettlement

    if Payment.objects.filter(
        booking__worker=worker, purpose=Payment.Purpose.BOOKING, status=Payment.Status.PENDING,
        method=Payment.Method.CASH,
    ).exists():
        block("cash_to_confirm", _("A customer says they paid you in cash. Confirm it, or report a problem."))
    if WorkerSettlement.objects.filter(worker=worker, status=WorkerSettlement.Status.REQUESTED).exists():
        block("open_settlement", _("You have an open payout or commission payment."))
        return
    balance = wallet.balance_of(worker)
    if balance < 0:
        block("commission_owed", _("You owe {amount} in commission. Pay it first.").format(amount=money(-balance)))
    elif balance > 0:
        block("payout_due", _("KaamNow owes you {amount}. Ask for a payout in your wallet, or contact support.")
              .format(amount=money(balance)))


# --------------------------------------------------------------------------
# Deleting
# --------------------------------------------------------------------------
class _Files:
    """Collects stored files, to erase once the database change is safely saved."""

    def __init__(self):
        self.items = []

    def add(self, *fields):
        self.items += [(f.storage, f.name) for f in fields if f]

    def add_all(self, queryset, field):
        for row in queryset:
            self.add(getattr(row, field))

    def erase_on_commit(self):
        transaction.on_commit(self._erase)

    def _erase(self):
        for storage, name in self.items:
            try:
                storage.delete(name)
            except Exception:  # noqa: BLE001 - one missing file must not keep the others
                logger.exception("Could not erase the file %s of a deleted account", name)


@transaction.atomic
def delete_account(user, request=None):
    user = User.objects.select_for_update().get(pk=user.pk)
    if user.deleted_at is not None:
        raise ConflictError(_("This account is already deleted."))
    if user.is_platform_admin:
        raise BusinessRuleError(_("Administrator accounts cannot be deleted from the app."), status_code=403)
    worker = WorkerProfile.objects.select_for_update().filter(user=user).first()
    waiting = blockers(user)
    if waiting:
        raise ConflictError(" ".join(b["message"] for b in waiting), code="unfinished_business")

    now = timezone.now()
    DeletedAccount.objects.create(
        user=user, full_name=user.full_name, deleted_at=now,
        cnic_number=(worker.cnic_number or "") if worker else "",
    )
    files = _Files()
    _close_customer_side(user, files)
    if worker is not None:
        _close_worker_side(worker, files)
    _erase_shared(user, files)
    _erase_user(user, files, now)
    audit(user, AuditLog.Action.ACCOUNT_DELETED, user, request, role=user.role)
    files.erase_on_commit()


def _close_customer_side(user, files):
    from apps.addresses.models import SavedAddress
    from apps.favourites.models import FavouriteWorker
    from apps.jobphotos.models import JobPhoto
    from apps.jobs.models import ServiceRequest, ServiceRequestImage
    from apps.jobs.services import cancel_service_request
    from apps.membership.models import CustomerMembership
    from apps.recurring.models import RecurringJob
    from apps.reviews.models import ReviewPhoto
    from apps.tips.models import Tip
    from apps.voicenotes.models import RequestVoiceNote

    RecurringJob.objects.filter(customer=user).delete()
    requests = ServiceRequest.objects.filter(customer=user)
    for service_request in requests.filter(status=ServiceRequest.Status.OPEN):
        cancel_service_request(service_request, user)  # tells the workers who sent an offer

    images = ServiceRequestImage.objects.filter(request__customer=user)
    notes = RequestVoiceNote.objects.filter(request__customer=user)
    job_photos = JobPhoto.objects.filter(booking__customer=user)
    review_photos = ReviewPhoto.objects.filter(review__customer=user)
    for rows, field in ((images, "image"), (notes, "audio"), (job_photos, "image"), (review_photos, "image")):
        files.add_all(rows, field)
        rows.delete()

    requests.filter(booking__isnull=True).delete()
    for kept in requests:  # booked jobs stay as records: the area, not the home
        kept.address = ""
        kept.latitude, kept.longitude = round(kept.latitude, 2), round(kept.longitude, 2)  # about 1 km
        kept.save(update_fields=["address", "latitude", "longitude", "updated_at"])

    CustomerMembership.objects.filter(
        customer=user, status__in=[CustomerMembership.Status.ACTIVE, CustomerMembership.Status.PENDING_PAYMENT],
    ).update(status=CustomerMembership.Status.CANCELLED, updated_at=timezone.now())
    Tip.objects.filter(customer=user).update(message="")
    SavedAddress.objects.filter(user=user).delete()
    FavouriteWorker.objects.filter(customer=user).delete()


def _close_worker_side(worker, files):
    from apps.billing.models import FeaturedListing, WorkerSubscription
    from apps.jobphotos.models import JobPhoto
    from apps.jobs.models import ServiceRequest
    from apps.jobs.services import open_to_everyone
    from apps.offers.models import WorkerOffer
    from apps.recurring import services as recurring
    from apps.recurring.models import RecurringJob
    from apps.tips.models import Tip

    now = timezone.now()
    for plan in RecurringJob.objects.filter(worker=worker).select_related("customer"):
        if plan.status == RecurringJob.Status.CANCELLED:
            plan.worker = None
            plan.save(update_fields=["worker", "updated_at"])
        else:
            recurring.leave(plan, worker)
    WorkerOffer.objects.filter(worker=worker, booking__isnull=True).delete()
    for invited in ServiceRequest.objects.filter(invited_worker=worker, status=ServiceRequest.Status.OPEN):
        open_to_everyone(invited, declined_by=worker)

    portfolio = worker.portfolio.all()
    job_photos = JobPhoto.objects.filter(booking__worker=worker)
    for rows in (portfolio, job_photos):
        files.add_all(rows, "image")
        rows.delete()
    for rows in (worker.services, worker.working_hours, worker.time_off, worker.packages, worker.skill_tests,
                 worker.favourited_by, worker.locations):
        rows.all().delete()

    for model in (WorkerSubscription, FeaturedListing):
        model.objects.filter(
            worker=worker, status__in=[model.Status.ACTIVE, model.Status.PENDING_PAYMENT]
        ).update(status=model.Status.CANCELLED, updated_at=now)
    Tip.objects.filter(worker=worker, status=Tip.Status.PENDING).update(status=Tip.Status.CANCELLED, updated_at=now)

    files.add(worker.profile_picture)
    worker.cnic_number = None  # kept in DeletedAccount, so the same person can register again
    worker.profile_picture = None
    worker.bio = worker.service_area = worker.rejection_reason = ""
    worker.experience_years = 0
    worker.base_latitude = worker.base_longitude = None
    worker.is_available = False
    worker.badges = []
    worker.save()


def _erase_shared(user, files):
    """Things both customers and workers have."""
    from apps.business.models import BusinessMember
    from apps.chat.models import ChatMessage
    from apps.helpchat.models import SupportConversation
    from apps.notifications.models import DeviceToken, Notification, WebPushSubscription
    from apps.promotions.models import CreditEntry, ReferralCode
    from apps.safety.models import EmergencyContact, TripShare

    messages = ChatMessage.objects.filter(sender=user)
    files.add_all(messages.exclude(audio=""), "audio")
    messages.delete()
    for model in (BusinessMember, SupportConversation, DeviceToken, Notification, WebPushSubscription,
                  ReferralCode, EmergencyContact):
        model.objects.filter(user=user).delete()
    TripShare.objects.filter(created_by=user).delete()
    PhoneCode.objects.filter(phone=user.phone).delete()
    # The friend who invited them has their name on the reward.
    CreditEntry.objects.filter(referral__referee=user).exclude(user=user).update(note=DELETED_NAME)


def _erase_user(user, files, now):
    from .services import sign_out_everywhere

    files.add(user.avatar)
    user.full_name = DELETED_NAME
    user.phone = f"x{user.pk}"  # not a phone number: the real one is free to sign up again
    user.email = None
    user.avatar = None
    user.default_address = ""
    user.phone_verified_at = None
    user.city = None
    user.area = ""
    user.is_active = False
    user.deleted_at = now
    user.set_unusable_password()
    user.save()
    sign_out_everywhere(user)


# --------------------------------------------------------------------------
# Erasing the rest when its time is up (daily task)
# --------------------------------------------------------------------------
def erase_expired(now=None):
    """Returns how many accounts had their (documents, identity) erased."""
    now = now or timezone.now()
    documents = DeletedAccount.objects.filter(
        documents_erased_at__isnull=True, deleted_at__lte=now - DOCUMENTS_KEPT)
    identity = DeletedAccount.objects.filter(
        identity_erased_at__isnull=True, deleted_at__lte=now - IDENTITY_KEPT)
    return (sum(_erase_documents(pk, now) for pk in list(documents.values_list("pk", flat=True))),
            sum(_erase_identity(pk, now) for pk in list(identity.values_list("pk", flat=True))))


@transaction.atomic
def _erase_documents(pk, now):
    from .models import WorkerDocument

    account = DeletedAccount.objects.select_for_update().get(pk=pk)
    files = _Files()
    documents = WorkerDocument.objects.filter(worker__user=account.user_id)
    files.add_all(documents, "file")
    documents.delete()
    account.documents_erased_at = now
    account.save(update_fields=["documents_erased_at"])
    files.erase_on_commit()
    return 1


@transaction.atomic
def _erase_identity(pk, now):
    """The amounts stay for the books, but nothing says who they belong to."""
    from apps.billing.models import Payment, WorkerSettlement
    from apps.safety.models import SosAlert
    from apps.support.models import Complaint

    account = DeletedAccount.objects.select_for_update().select_related("user").get(pk=pk)
    user = account.user
    WorkerSettlement.objects.filter(worker__user=user).update(account_title="", account_number="")
    Payment.objects.filter(payer=user).update(gateway_response={})
    Complaint.objects.filter(raised_by=user).update(subject="", description="", resolution="")
    SosAlert.objects.filter(raised_by=user).update(latitude=None, longitude=None, note="", admin_note="")
    AuditLog.objects.filter(actor=user).update(ip_address=None)
    account.full_name = ""
    if not user.is_suspended:  # a banned worker's CNIC number stays, so they cannot register again
        account.cnic_number = ""
    account.identity_erased_at = now
    account.save(update_fields=["full_name", "cnic_number", "identity_erased_at"])
    return 1
