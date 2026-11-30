"""Adds Lahore, the launch city, and puts the jobs already posted there in it."""
from decimal import Decimal
import math

from django.conf import settings
from django.db import migrations


def _km(lat1, lng1, lat2, lng2):
    lat1, lng1, lat2, lng2 = (float(v) for v in (lat1, lng1, lat2, lng2))
    p1, p2 = math.radians(lat1), math.radians(lat2)
    a = math.sin((p2 - p1) / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(math.radians(lng2 - lng1) / 2) ** 2
    return 6371.0088 * 2 * math.asin(math.sqrt(a))


def seed(apps, schema_editor):
    City = apps.get_model("cities", "City")
    ServiceRequest = apps.get_model("jobs", "ServiceRequest")
    app = settings.KAAMNOW_APP
    lat, lng = Decimal(str(app["CITY_LATITUDE"])).quantize(Decimal("0.000001")), Decimal(
        str(app["CITY_LONGITUDE"])).quantize(Decimal("0.000001"))
    city, _ = City.objects.get_or_create(
        slug="lahore",
        defaults={"name": "Lahore", "name_ur": "لاہور", "latitude": lat, "longitude": lng,
                  "radius_km": Decimal("50.0"), "is_active": True},
    )
    ids = [r.pk for r in ServiceRequest.objects.filter(city__isnull=True).only("pk", "latitude", "longitude")
           if _km(city.latitude, city.longitude, r.latitude, r.longitude) <= float(city.radius_km)]
    ServiceRequest.objects.filter(pk__in=ids).update(city=city)


class Migration(migrations.Migration):
    dependencies = [
        ("cities", "0001_initial"),
        ("jobs", "0009_servicerequest_city"),
    ]

    operations = [migrations.RunPython(seed, migrations.RunPython.noop)]
