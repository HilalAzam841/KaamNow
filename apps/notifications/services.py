"""Notification service.

Every notification is stored in the database (in-app history) and sent as a
push notification through `get_push_sender()`. When Firebase is configured
the FCM sender queues a Celery task per recipient; otherwise pushes are
skipped and only the in-app history is kept.
"""

import logging

from django.conf import settings
from django.db import transaction
from django.utils import timezone, translation

from . import fcm, webpush
from .models import Notification

logger = logging.getLogger(__name__)


class NullPushSender:
    def send(self, user, title, body, data):
        logger.debug("Push (FCM not configured) to user %s: %s", user.pk, title)


class FCMPushSender:
    def send(self, user, title, body, data):
        from .tasks import send_push

        payload = {k: (str(v) if not isinstance(v, (str, int, float, bool)) else v) for k, v in (data or {}).items()}
        transaction.on_commit(lambda: send_push.delay(user.pk, title, body, payload))


class WebPushSender:
    def send(self, user, title, body, data):
        from .tasks import send_web_push

        payload = {k: (str(v) if not isinstance(v, (str, int, float, bool)) else v) for k, v in (data or {}).items()}
        transaction.on_commit(lambda: send_web_push.delay(user.pk, title, body, payload))


class CombinedPushSender:
    def __init__(self, senders):
        self.senders = senders

    def send(self, user, title, body, data):
        for sender in self.senders:
            sender.send(user, title, body, data)


def get_push_sender():
    """Firebase (mobile apps, once configured) and standard web push (browsers), whichever are set up."""
    senders = []
    if fcm.is_configured():
        senders.append(FCMPushSender())
    if webpush.is_configured():
        senders.append(WebPushSender())
    if not senders:
        return NullPushSender()
    return senders[0] if len(senders) == 1 else CombinedPushSender(senders)


def render_for(user, *texts):
    """Renders lazy (gettext_lazy / format_lazy) texts in the recipient's own language.

    Alerts are written when something happens, often in another user's request or in a
    background task, so the language comes from the recipient's account, not the request.
    """
    language = getattr(user, "language", "") or settings.LANGUAGE_CODE
    with translation.override(language):
        return [str(t) for t in texts]


def push_only(user, type, title, body, data=None):
    """Push without storing in-app history (used for high-volume events such as chat messages)."""
    if user.deleted_at is not None:
        return
    title, body = render_for(user, title, body)
    get_push_sender().send(user, title, body, {**(data or {}), "type": type})


def notify(user, type, title, body, data=None):
    if user.deleted_at is not None:  # nobody to tell
        return None
    data = data or {}
    title, body = render_for(user, title, body)
    notification = Notification.objects.create(user=user, type=type, title=title, body=body, data=data)
    get_push_sender().send(user, title, body, {**data, "type": type, "notification_id": notification.pk})
    _live(notification)
    return notification


def _live(notification):
    """Tells the user's open app at once (no Firebase needed), so it can show the alert and reload."""
    from apps.common.realtime import broadcast_to_user

    broadcast_to_user(notification.user_id, "notification", {
        "id": notification.pk, "type": notification.type, "title": str(notification.title),
        "body": str(notification.body), "data": notification.data, "created_at": notification.created_at,
    })


def notify_many(users, type, title, body, data=None):
    data = data or {}
    rendered = [(u, *render_for(u, title, body)) for u in users if u.deleted_at is None]
    objs = [Notification(user=u, type=type, title=t, body=b, data=data) for u, t, b in rendered]
    created = Notification.objects.bulk_create(objs)
    sender = get_push_sender()
    for u, t, b in rendered:
        sender.send(u, t, b, {**data, "type": type})
    for n in created:
        _live(n)
    return created


def mark_read(notification):
    if not notification.is_read:
        notification.is_read = True
        notification.read_at = timezone.now()
        notification.save(update_fields=["is_read", "read_at"])
    return notification
