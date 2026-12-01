from django.conf import settings
from django.db import models

from apps.common.models import TimeStampedModel


class SupportConversation(TimeStampedModel):
    """One help chat per customer or worker with the KaamNow team. Closed chats open again on a new message."""

    class Status(models.TextChoices):
        WAITING = "waiting", "Waiting for KaamNow"
        OPEN = "open", "Answered"
        CLOSED = "closed", "Closed"

    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="support_conversation")
    status = models.CharField(max_length=10, choices=Status.choices, default=Status.WAITING, db_index=True)
    last_message_at = models.DateTimeField(null=True, blank=True, db_index=True)
    last_message_preview = models.CharField(max_length=140, blank=True)
    # Messages the other side has not read yet.
    user_unread = models.PositiveIntegerField(default=0)
    admin_unread = models.PositiveIntegerField(default=0)
    closed_at = models.DateTimeField(null=True, blank=True)
    closed_by = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True,
                                  related_name="+")

    class Meta:
        ordering = ["-last_message_at", "-id"]

    def __str__(self):
        return f"Support chat #{self.pk} ({self.user})"


class SupportMessage(models.Model):
    conversation = models.ForeignKey(SupportConversation, on_delete=models.CASCADE, related_name="messages")
    sender = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, related_name="+")
    from_staff = models.BooleanField(default=False)
    body = models.TextField(max_length=2000)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        ordering = ["created_at", "id"]
        indexes = [models.Index(fields=["conversation", "created_at"])]

    def __str__(self):
        return f"Support message #{self.pk}"
