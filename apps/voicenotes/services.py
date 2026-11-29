"""Voice notes on jobs.

The customer can record one short voice note (up to MAX_SECONDS, MAX_BYTES) describing the
problem, while the job is open for offers. It is stored privately. Who can play it:
- the customer who posted the job;
- the worker whose offer the customer accepted (through the booking), never the workers who
  are only bidding;
- admins, for disputes (every play is audited).

The file type is worked out from its first bytes, not from the name or the header the client
sends, and the stored name is random.
"""

from django.core.files.base import ContentFile
from django.db import transaction
from django.utils.translation import gettext as _
from rest_framework import status as http_status

from apps.common.exceptions import BusinessRuleError
from apps.jobs.models import ServiceRequest

from .models import MAX_BYTES, MAX_SECONDS, RequestVoiceNote

# (content type, extension) by file signature.
_FORMATS = (
    ("audio/mp4", "m4a"),   # AAC in MP4 (Android, iPhone): "....ftyp"
    ("audio/ogg", "ogg"),   # Opus in Ogg (Firefox): "OggS"
    ("audio/webm", "webm"), # Opus in WebM (Chrome): EBML header
    ("audio/wav", "wav"),   # "RIFF....WAVE"
    ("audio/mpeg", "mp3"),  # "ID3" or an MPEG frame sync
)


def sniff(head: bytes):
    """Returns (content type, extension) for a supported audio file, or None."""
    if len(head) >= 12 and head[4:8] == b"ftyp":
        return _FORMATS[0]
    if head.startswith(b"OggS"):
        return _FORMATS[1]
    if head.startswith(b"\x1a\x45\xdf\xa3"):
        return _FORMATS[2]
    if head.startswith(b"RIFF") and head[8:12] == b"WAVE":
        return _FORMATS[3]
    if head.startswith(b"ID3") or (len(head) >= 2 and head[0] == 0xFF and head[1] & 0xE0 == 0xE0):
        return _FORMATS[4]
    return None


def _owner_open(request, user):
    if request.customer_id != user.pk:
        raise BusinessRuleError(_("Only the customer who posted the job can change its voice note."), status_code=403)
    if request.status != ServiceRequest.Status.OPEN:
        raise BusinessRuleError(_("The voice note can only be changed while the job is open for offers."),
                                code="voice_note_closed", status_code=http_status.HTTP_409_CONFLICT)


@transaction.atomic
def save_voice_note(request, user, upload, seconds):
    request = ServiceRequest.objects.select_for_update().get(pk=request.pk)
    _owner_open(request, user)
    if upload.size > MAX_BYTES:
        raise BusinessRuleError(_("The voice note is too large. Keep it under 2 minutes."), code="voice_note_invalid")
    if not 1 <= seconds <= MAX_SECONDS:
        raise BusinessRuleError(_("A voice note can be up to 2 minutes long."), code="voice_note_invalid")
    data = upload.read(MAX_BYTES + 1)
    if len(data) > MAX_BYTES:
        raise BusinessRuleError(_("The voice note is too large. Keep it under 2 minutes."), code="voice_note_invalid")
    fmt = sniff(data[:16])
    if fmt is None:
        raise BusinessRuleError(_("This is not a supported audio recording."), code="voice_note_invalid")
    content_type, ext = fmt
    old = RequestVoiceNote.objects.filter(request=request).first()
    if old is not None:
        old.audio.delete(save=False)
        old.delete()
    note = RequestVoiceNote(request=request, content_type=content_type, seconds=seconds, size=len(data))
    note.audio.save(f"voice.{ext}", ContentFile(data), save=False)
    note.save()
    return note


@transaction.atomic
def delete_voice_note(request, user):
    request = ServiceRequest.objects.select_for_update().get(pk=request.pk)
    _owner_open(request, user)
    note = RequestVoiceNote.objects.filter(request=request).first()
    if note is not None:
        note.audio.delete(save=False)
        note.delete()


def info(request, url):
    """What the app shows: length and where to download it (with the viewer's login)."""
    note = getattr(request, "voice_note", None) if hasattr(request, "voice_note") else None
    if note is None:
        return None
    return {"seconds": note.seconds, "content_type": note.content_type, "url": url}
