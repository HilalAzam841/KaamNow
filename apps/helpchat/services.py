"""Support chat between a customer or worker and the KaamNow team.

Each user has one conversation. A message from the user puts it in "waiting" (the admins
are told once, not for every message); a reply from an admin makes it "open" and tells the
user. An admin closes it when the problem is sorted; a new message from the user opens it again.
"""

from django.db import transaction
from django.db.models import F, Q
from django.utils import timezone
from django.utils.translation import gettext as _

from apps.common.exceptions import BusinessRuleError, ConflictError
from apps.common.i18n import t
from apps.notifications.models import Notification
from apps.notifications.services import notify

from .models import SupportConversation, SupportMessage

MAX_LENGTH = 2000


def _clean(body):
    body = (body or "").strip()
    if not body:
        raise BusinessRuleError(_("Message cannot be empty."))
    if len(body) > MAX_LENGTH:
        raise BusinessRuleError(_("Message is too long (max 2000 characters)."))
    return body


def _admins():
    from apps.accounts.models import User

    return User.objects.filter(Q(is_staff=True) | Q(role=User.Role.ADMIN), is_active=True)


def conversation_for(user):
    """The user's conversation, or None if they have never written."""
    return SupportConversation.objects.filter(user=user).first()


@transaction.atomic
def user_send(user, body):
    if user.is_platform_admin:
        raise BusinessRuleError(_("Admins answer support chats from the admin pages."), status_code=403)
    body = _clean(body)
    conversation, _created = SupportConversation.objects.get_or_create(user=user)
    conversation = SupportConversation.objects.select_for_update().get(pk=conversation.pk)
    was_waiting = conversation.status == SupportConversation.Status.WAITING and not _created
    message = SupportMessage.objects.create(conversation=conversation, sender=user, body=body)
    conversation.status = SupportConversation.Status.WAITING
    conversation.last_message_at = message.created_at
    conversation.last_message_preview = body[:140]
    conversation.admin_unread = F("admin_unread") + 1
    conversation.closed_at = None
    conversation.closed_by = None
    conversation.save()
    conversation.refresh_from_db()
    if not was_waiting:
        # Tell the team once per waiting chat, not for every message in it.
        for admin in _admins():
            notify(admin, Notification.Type.SUPPORT, t("New support message from {name}", name=user.full_name),
                   body[:120], {"support_chat_id": conversation.pk})
    return message


@transaction.atomic
def admin_reply(conversation, admin_user, body):
    body = _clean(body)
    conversation = SupportConversation.objects.select_for_update().get(pk=conversation.pk)
    message = SupportMessage.objects.create(conversation=conversation, sender=admin_user, from_staff=True, body=body)
    conversation.status = SupportConversation.Status.OPEN
    conversation.last_message_at = message.created_at
    conversation.last_message_preview = body[:140]
    conversation.user_unread = F("user_unread") + 1
    conversation.admin_unread = 0  # replying means the admin has read the chat
    conversation.closed_at = None
    conversation.closed_by = None
    conversation.save()
    conversation.refresh_from_db()
    notify(conversation.user, Notification.Type.SUPPORT, t("KaamNow support replied"), body[:120],
           {"support_chat_id": conversation.pk})
    return message


@transaction.atomic
def close(conversation, admin_user):
    conversation = SupportConversation.objects.select_for_update().get(pk=conversation.pk)
    if conversation.status == SupportConversation.Status.CLOSED:
        raise ConflictError(_("This chat is already closed."))
    conversation.status = SupportConversation.Status.CLOSED
    conversation.closed_at = timezone.now()
    conversation.closed_by = admin_user
    conversation.admin_unread = 0
    conversation.save()
    return conversation


def mark_read_by_user(conversation):
    SupportConversation.objects.filter(pk=conversation.pk).update(user_unread=0)


def mark_read_by_admin(conversation):
    SupportConversation.objects.filter(pk=conversation.pk).update(admin_unread=0)


def recent_jobs(user, limit=5):
    """The user's last bookings (as customer or as worker), for the admin answering their chat."""
    from apps.jobs.models import Booking

    return Booking.objects.filter(Q(customer=user) | Q(worker__user=user)).select_related(
        "request__category", "customer", "worker__user").order_by("-created_at")[:limit]
