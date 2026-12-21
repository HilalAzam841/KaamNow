"""Which city and area each user is in, so admins can filter and count users by place.

Workers: their base location and the first part of their service area ("Gulberg, Lahore" -> "Gulberg").
Customers: their default saved address (or newest one), else their newest posted job.
Kept up to date by the signals in apps.cities.signals; `refresh_user_locations` redoes everyone.
"""
from apps.accounts.models import User

from .services import active_cities, city_for_point


def _area_from_service_area(text):
    return (text or "").split(",")[0].strip()[:100]


def _location(user):
    """(latitude, longitude, area, fallback_city) for a user, or Nones when unknown."""
    if user.role == User.Role.WORKER:
        profile = getattr(user, "worker_profile", None)
        if profile is None:
            return None, None, "", None
        return profile.base_latitude, profile.base_longitude, _area_from_service_area(profile.service_area), None

    address = user.saved_addresses.order_by("-is_default", "-created_at").first()
    if address is not None:
        return address.latitude, address.longitude, (address.area or "").strip(), None
    job = user.service_requests.order_by("-created_at").first()
    if job is not None:
        return job.latitude, job.longitude, (job.area or "").strip(), job.city
    return None, None, "", None


def locate(user, cities=None):
    """(city, area) for the user."""
    lat, lng, area, fallback = _location(user)
    city = None
    if lat is not None and lng is not None:
        city = city_for_point(lat, lng, cities)
    return city or fallback, area


def refresh_user_location(user, cities=None):
    """Work out the user's city and area again and save them if they changed."""
    city, area = locate(user, cities)
    if user.city_id != (city.pk if city else None) or user.area != area:
        user.city, user.area = city, area
        User.objects.filter(pk=user.pk).update(city=city, area=area)
    return user


def refresh_all(queryset=None):
    """Recompute every user's place (after cities change). Returns how many users changed."""
    cities = active_cities()
    changed = 0
    qs = (queryset if queryset is not None else User.objects.all()).select_related("worker_profile")
    for user in qs.iterator(chunk_size=500):
        before = (user.city_id, user.area)
        refresh_user_location(user, cities)
        changed += (user.city_id, user.area) != before
    return changed
