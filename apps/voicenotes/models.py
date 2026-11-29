from django.db import models

from apps.common.models import TimeStampedModel
from apps.common.storage import private_storage
from apps.common.utils import RandomUploadPath

MAX_SECONDS = 120
MAX_BYTES = 2 * 1024 * 1024


class RequestVoiceNote(TimeStampedModel):
    """A short recording in which the customer describes the problem.

    Private: only the customer and, once an offer is accepted, the booked worker can play it
    (and admins, audited). Workers who are only bidding never get it."""

    request = models.OneToOneField("jobs.ServiceRequest", on_delete=models.CASCADE, related_name="voice_note")
    audio = models.FileField(storage=private_storage, upload_to=RandomUploadPath("voice_notes"))
    content_type = models.CharField(max_length=40)
    seconds = models.PositiveSmallIntegerField()
    size = models.PositiveIntegerField()

    def __str__(self):
        return f"Voice note for request #{self.request_id}"
