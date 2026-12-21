"""Fills in the new user city and area for everyone who signed up before they existed."""
import math

from django.db import migrations


def _km(lat1, lng1, lat2, lng2):
    lat1, lng1, lat2, lng2 = (float(v) for v in (lat1, lng1, lat2, lng2))
    p1, p2 = math.radians(lat1), math.radians(lat2)
    a = math.sin((p2 - p1) / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(math.radians(lng2 - lng1) / 2) ** 2
    return 6371.0088 * 2 * math.asin(math.sqrt(a))


def place(apps, schema_editor):
    City = apps.get_model("cities", "City")
    User = apps.get_model("accounts", "User")
    WorkerProfile = apps.get_model("accounts", "WorkerProfile")
    SavedAddress = apps.get_model("addresses", "SavedAddress")
    ServiceRequest = apps.get_model("jobs", "ServiceRequest")
    cities = list(City.objects.filter(is_active=True))

    def city_for(lat, lng):
        best, best_km = None, None
        for c in cities:
            km = _km(c.latitude, c.longitude, lat, lng)
            if km <= float(c.radius_km) and (best_km is None or km < best_km):
                best, best_km = c, km
        return best

    for user in User.objects.all().iterator():
        lat = lng = fallback = None
        area = ""
        if user.role == "worker":
            p = WorkerProfile.objects.filter(user=user).first()
            if p:
                lat, lng, area = p.base_latitude, p.base_longitude, (p.service_area or "").split(",")[0].strip()
        else:
            a = SavedAddress.objects.filter(user=user).order_by("-is_default", "-created_at").first()
            if a:
                lat, lng, area = a.latitude, a.longitude, (a.area or "").strip()
            else:
                j = ServiceRequest.objects.filter(customer=user).order_by("-created_at").first()
                if j:
                    lat, lng, area, fallback = j.latitude, j.longitude, (j.area or "").strip(), j.city
        city = city_for(lat, lng) if lat is not None and lng is not None else None
        User.objects.filter(pk=user.pk).update(city=city or fallback, area=area[:100])


class Migration(migrations.Migration):
    dependencies = [
        ("cities", "0002_seed_lahore"),
        ("accounts", "0006_user_city_area"),
        ("addresses", "0001_initial"),
        ("jobs", "0011_servicerequest_is_priority"),
    ]

    operations = [migrations.RunPython(place, migrations.RunPython.noop)]
