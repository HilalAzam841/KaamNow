from django.utils.translation import gettext as _
from datetime import timedelta

from django.conf import settings
from django.core.files.base import ContentFile
from django.db import transaction
from django.utils import timezone
from rest_framework import status as http_status

from apps.common.exceptions import BusinessRuleError
from apps.common.realtime import broadcast_to_booking
from apps.jobs.models import Booking
from apps.common.i18n import t
from apps.notifications.models import Notification
from apps.notifications.services import push_only

from apps.voicenotes.models import MAX_BYTES, MAX_SECONDS
from apps.voicenotes.services import sniff

from .models import ChatMessage


def chat_is_open(booking):
    if booking.is_active:
        return True
    # While a work guarantee claim is open, the customer and worker can talk it through.
    claim = getattr(booking, "guarantee_claim", None) if hasattr(booking, "guarantee_claim") else None
    if claim is not None and claim.is_open:
        return True
    if booking.status == Booking.Status.COMPLETED and booking.completed_at:
        window = timedelta(hours=settings.KAAMNOW["CHAT_OPEN_HOURS_AFTER_COMPLETION"])
        return timezone.now() <= booking.completed_at + window
    return False


def serialize_message(message):
    return {
        "id": message.pk,
        "booking": message.booking_id,
        "sender": message.sender_id,
        "body": message.body,
        "voice": message.voice_info(),
        "is_read": message.is_read,
        "created_at": message.created_at,
    }


def _check_can_send(booking, sender):
    if sender.pk not in (booking.customer_id, booking.worker.user_id):
        raise BusinessRuleError(_("You are not part of this booking."), status_code=403)
    if not chat_is_open(booking):
        raise BusinessRuleError(_("Chat is closed for this booking."), status_code=http_status.HTTP_409_CONFLICT)


def _deliver(booking, sender, message, preview):
    broadcast_to_booking(booking.pk, "chat.message", serialize_message(message))
    recipient = booking.worker.user if sender.pk == booking.customer_id else booking.customer
    transaction.on_commit(lambda: push_only(
        recipient, Notification.Type.CHAT_MESSAGE, t("Message from {name}", name=sender.full_name.split(" ")[0]),
        preview, {"booking_id": booking.pk, "message_id": message.pk},
    ))


@transaction.atomic
def send_message(booking, sender, body):
    if sender.pk not in (booking.customer_id, booking.worker.user_id):
        raise BusinessRuleError(_("You are not part of this booking."), status_code=403)
    body = (body or "").strip()
    if not body:
        raise BusinessRuleError(_("Message cannot be empty."))
    if len(body) > 2000:
        raise BusinessRuleError(_("Message is too long (max 2000 characters)."))
    _check_can_send(booking, sender)
    message = ChatMessage.objects.create(booking=booking, sender=sender, body=body)
    _deliver(booking, sender, message, body[:120])
    return message


@transaction.atomic
def send_voice_message(booking, sender, upload, seconds):
    """A recorded voice message (up to 2 minutes). The type comes from the file's first bytes."""
    _check_can_send(booking, sender)
    if not 1 <= seconds <= MAX_SECONDS:
        raise BusinessRuleError(_("A voice note can be up to 2 minutes long."), code="voice_note_invalid")
    if upload.size > MAX_BYTES:
        raise BusinessRuleError(_("The voice note is too large. Keep it under 2 minutes."), code="voice_note_invalid")
    data = upload.read(MAX_BYTES + 1)
    if len(data) > MAX_BYTES:
        raise BusinessRuleError(_("The voice note is too large. Keep it under 2 minutes."), code="voice_note_invalid")
    fmt = sniff(data[:16])
    if fmt is None:
        raise BusinessRuleError(_("This is not a supported audio recording."), code="voice_note_invalid")
    content_type, ext = fmt
    message = ChatMessage(booking=booking, sender=sender, body="", audio_content_type=content_type,
                          audio_seconds=seconds)
    message.audio.save(f"voice.{ext}", ContentFile(data), save=False)
    message.save()
    _deliver(booking, sender, message, t("Voice message ({seconds}s)", seconds=seconds))
    return message


def mark_read(booking, reader):
    now = timezone.now()
    updated = ChatMessage.objects.filter(booking=booking, is_read=False).exclude(sender=reader).update(
        is_read=True, read_at=now
    )
    if updated:
        broadcast_to_booking(booking.pk, "chat.read", {"reader": reader.pk, "read_at": now})
    return updated
