from django.conf import settings
from django.db import models

from apps.common.storage import private_storage
from apps.common.utils import RandomUploadPath


class ChatMessage(models.Model):
    """A message between the customer and the worker of one booking."""

    booking = models.ForeignKey("jobs.Booking", on_delete=models.CASCADE, related_name="messages")
    sender = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="sent_messages")
    body = models.TextField(max_length=2000, blank=True)
    # A voice message: private recording, played with the participant's login only.
    audio = models.FileField(storage=private_storage, upload_to=RandomUploadPath("chat_voice"), blank=True)
    audio_content_type = models.CharField(max_length=40, blank=True)
    audio_seconds = models.PositiveSmallIntegerField(null=True, blank=True)
    is_read = models.BooleanField(default=False)
    read_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ["created_at", "id"]
        indexes = [models.Index(fields=["booking", "created_at"]), models.Index(fields=["booking", "is_read"])]

    @property
    def has_voice(self):
        return bool(self.audio)

    def voice_info(self):
        if not self.audio:
            return None
        return {
            "seconds": self.audio_seconds,
            "content_type": self.audio_content_type,
            "url": f"/api/v1/bookings/{self.booking_id}/messages/{self.pk}/voice/",
        }

    def __str__(self):
        return f"Message #{self.pk} on booking #{self.booking_id}"
