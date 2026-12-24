"""Tells open apps to reload when a job or an offer changes, so nobody refreshes by hand.

Sends a silent `refresh` event over ws/me/ (no alert, no notification row):
- a job is posted, opened to everyone, cancelled, booked or expires: the customer, every worker
  nearby who offers that service (their job feed) and every worker who made an offer;
- an offer is made, changed, countered, accepted, rejected or withdrawn: the customer and the worker.
Alerts with a title still come from apps.notifications. Best effort: REST stays the source of truth.
"""
from django.db.models.signals import post_save
from django.dispatch import receiver

from apps.common.realtime import broadcast_to_user
from apps.offers.models import WorkerOffer

from .models import ServiceRequest

REFRESH = "refresh"
JOB_FIELDS = {"status", "invited_worker"}


def _send(user_ids, what, **data):
    for user_id in {u for u in user_ids if u}:
        broadcast_to_user(user_id, REFRESH, {"what": what, **data})


def workers_to_tell(service_request):
    """User ids of the workers whose feed or offers list may show this job."""
    from .services import find_nearby_workers

    ids = set(WorkerOffer.objects.filter(request=service_request).values_list("worker__user_id", flat=True))
    if service_request.invited_worker_id:
        ids.add(service_request.invited_worker.user_id)
    else:
        ids.update(w.user_id for w in find_nearby_workers(
            service_request.category, service_request.latitude, service_request.longitude,
            exclude_user=service_request.customer,
        ))
    return ids


@receiver(post_save, sender=ServiceRequest)
def job_changed(sender, instance, created, update_fields=None, raw=False, **kwargs):
    if raw or not (created or update_fields is None or JOB_FIELDS & set(update_fields)):
        return
    _send([instance.customer_id], "requests", request_id=instance.pk, status=instance.status)
    _send(workers_to_tell(instance), "jobs", request_id=instance.pk, status=instance.status)


@receiver(post_save, sender=WorkerOffer)
def offer_changed(sender, instance, raw=False, **kwargs):
    if raw:
        return
    request = instance.request
    _send([request.customer_id], "offers", request_id=request.pk, offer_id=instance.pk, status=instance.status)
    _send([instance.worker.user_id], "offers", request_id=request.pk, offer_id=instance.pk, status=instance.status)
