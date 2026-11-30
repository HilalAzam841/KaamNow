"""Which city a point is in, and what is offered there.

When no city is set up at all, KaamNow runs as before with no area limit (single-city mode).
"""
from django.utils.translation import gettext as _
from rest_framework import status as http_status

from apps.common.exceptions import BusinessRuleError
from apps.common.geo import haversine_km

from .models import City


def active_cities():
    return list(City.objects.filter(is_active=True).prefetch_related("categories"))


def city_for_point(latitude, longitude, cities=None):
    """The nearest active city whose area covers the point, or None."""
    best, best_km = None, None
    for city in active_cities() if cities is None else cities:
        km = haversine_km(city.latitude, city.longitude, latitude, longitude)
        if km <= float(city.radius_km) and (best_km is None or km < best_km):
            best, best_km = city, km
    return best


def served_names(cities):
    return ", ".join(c.display_name for c in cities)


def require_city(latitude, longitude):
    """The city for a new job. Raises when KaamNow does not work there yet.

    Returns None when no city is set up (no area limit).
    """
    cities = active_cities()
    if not cities:
        return None
    city = city_for_point(latitude, longitude, cities)
    if city is None:
        raise BusinessRuleError(
            _("KaamNow is not in this area yet. We work in: %(cities)s.") % {"cities": served_names(cities)},
            code="outside_service_area", status_code=http_status.HTTP_400_BAD_REQUEST,
        )
    return city


def category_ids(city):
    """Category ids offered in the city, or None for every active category."""
    if city is None:
        return None
    ids = [c.pk for c in city.categories.all()]
    return ids or None


def offers_category(city, category):
    ids = category_ids(city)
    return ids is None or category.pk in ids


def check_category(city, category):
    if not offers_category(city, category):
        raise BusinessRuleError(
            _("%(service)s is not offered in %(city)s yet.") % {"service": category.display_name,
                                                               "city": city.display_name},
            code="category_not_in_city",
        )


def emergency_fee(city, platform):
    if city is not None and city.emergency_fee is not None:
        return city.emergency_fee
    return platform.emergency_fee
