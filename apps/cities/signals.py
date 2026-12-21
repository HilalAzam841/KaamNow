"""Keep each user's city and area (apps.cities.user_location) up to date."""
from django.db import transaction
from django.db.models.signals import post_delete, post_save
from django.dispatch import receiver

from apps.accounts.models import WorkerProfile
from apps.addresses.models import SavedAddress
from apps.jobs.models import ServiceRequest

from .models import City
from .user_location import refresh_all, refresh_user_location


@receiver(post_save, sender=WorkerProfile)
def worker_profile_saved(sender, instance, raw=False, **kwargs):
    if not raw:
        refresh_user_location(instance.user)


@receiver(post_save, sender=SavedAddress)
@receiver(post_delete, sender=SavedAddress)
def address_changed(sender, instance, raw=False, **kwargs):
    if not raw:
        refresh_user_location(instance.user)


@receiver(post_save, sender=ServiceRequest)
def job_posted(sender, instance, created, raw=False, **kwargs):
    # A customer without a saved address is placed by the jobs they post.
    if created and not raw and instance.customer.city_id is None:
        refresh_user_location(instance.customer)


@receiver(post_save, sender=City)
@receiver(post_delete, sender=City)
def city_changed(sender, raw=False, **kwargs):
    if not raw:
        transaction.on_commit(refresh_all)
