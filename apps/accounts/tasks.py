from datetime import timedelta

from celery import shared_task
from django.utils import timezone

from .models import PhoneCode


@shared_task
def purge_old_phone_codes():
    """SMS codes are only needed for a day (the daily limit looks back 24 hours)."""
    deleted, _ = PhoneCode.objects.filter(created_at__lt=timezone.now() - timedelta(days=2)).delete()
    return deleted


@shared_task
def erase_deleted_accounts():
    """CNIC photos go 90 days after an account is deleted, the name on its payment records after 6 years."""
    from .deletion import erase_expired

    documents, identity = erase_expired()
    return {"documents": documents, "identity": identity}


@shared_task(autoretry_for=(Exception,), retry_backoff=60, max_retries=3)
def text_worker_decision(user_id, approved, reason=""):
    """SMS to a worker after an admin approves or rejects their registration, in their language."""
    from django.utils import translation

    from apps.common import sms
    from django.utils.translation import gettext as _

    from .models import User

    user = User.objects.filter(pk=user_id).first()
    if user is None or not sms.is_available():
        return False
    with translation.override(user.language or "en"):
        if approved:
            text = _("KaamNow: you are registered successfully. Open the app, go online and start getting jobs.")
        else:
            text = _("KaamNow: your registration was not approved: {reason}. Open the app to update your details.")
            text = text.format(reason=reason)
    sms.send(user.phone, text)
    return True
