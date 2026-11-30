from decimal import Decimal

import pytest

from apps.billing.models import PlatformSettings
from apps.catalog.models import ServiceCategory
from apps.cities.models import City
from apps.dashboard.models import AuditLog
from apps.jobs.models import ServiceRequest
from conftest import client_for, data, request_payload

KARACHI = ("24.860700", "67.001100")
MULTAN = ("30.157500", "71.524900")  # not set up


@pytest.fixture
def lahore(db):
    return City.objects.get(slug="lahore")  # added by the migration


@pytest.fixture
def karachi(db):
    return City.objects.create(name="Karachi", name_ur="کراچی", latitude=Decimal(KARACHI[0]),
                               longitude=Decimal(KARACHI[1]), radius_km=Decimal("45"), sort_order=1)


def post_job(customer, category, lat, lng, **kw):
    return client_for(customer).post("/api/v1/requests/", request_payload(category, lat=lat, lng=lng, **kw),
                                     format="json")


@pytest.mark.django_db
class TestPostingJobs:
    def test_lahore_is_set_up_and_jobs_get_their_city(self, customer, category, lahore):
        assert lahore.is_active and lahore.name_ur
        job = data(post_job(customer, category, "31.510000", "74.344000"))
        assert job["city"] == lahore.pk and job["city_name"] == "Lahore"

    def test_job_outside_every_city_is_refused(self, customer, category, lahore, karachi):
        resp = post_job(customer, category, *MULTAN)
        body = resp.json()
        assert resp.status_code == 400 and body["error"]["code"] == "outside_service_area"
        assert "Lahore" in body["error"]["message"] and "Karachi" in body["error"]["message"]
        assert not ServiceRequest.objects.exists()

    def test_new_city_takes_jobs(self, customer, category, karachi):
        job = data(post_job(customer, category, *KARACHI))
        assert job["city"] == karachi.pk

    def test_switched_off_city_takes_no_jobs(self, customer, category, karachi):
        karachi.is_active = False
        karachi.save()
        assert post_job(customer, category, *KARACHI).json()["error"]["code"] == "outside_service_area"

    def test_no_cities_means_no_area_limit(self, customer, category):
        City.objects.all().delete()
        job = data(post_job(customer, category, *MULTAN))
        assert job["city"] is None

    def test_city_can_limit_its_services(self, customer, category, karachi):
        plumber = ServiceCategory.objects.get(slug="plumber")
        karachi.categories.set([plumber])
        resp = post_job(customer, category, *KARACHI)
        assert resp.status_code == 400 and resp.json()["error"]["code"] == "category_not_in_city"
        assert data(post_job(customer, plumber, *KARACHI))["city"] == karachi.pk

    def test_city_emergency_fee_overrides_settings(self, customer, category, lahore, karachi):
        platform = PlatformSettings.load()
        platform.emergency_enabled, platform.emergency_fee = True, Decimal("500")
        platform.save()
        karachi.emergency_fee = Decimal("700")
        karachi.save()
        assert data(post_job(customer, category, *KARACHI, is_emergency=True))["emergency_fee"] == "700.00"
        assert data(post_job(customer, category, "31.510000", "74.344000", is_emergency=True))["emergency_fee"] == "500.00"

    def test_nearest_city_wins_where_areas_overlap(self, customer, category, lahore):
        near = City.objects.create(name="Kasur", latitude=Decimal("31.115600"), longitude=Decimal("74.446700"),
                                   radius_km=Decimal("30"))
        job = data(post_job(customer, category, "31.200000", "74.420000"))  # in both, nearer Kasur
        assert job["city"] == near.pk


@pytest.mark.django_db
class TestPublicEndpoints:
    def test_list_and_config(self, client, lahore, karachi):
        karachi_off = City.objects.create(name="Quetta", latitude=Decimal("30.18"), longitude=Decimal("66.97"),
                                          is_active=False)
        rows = data(client.get("/api/v1/cities/"))
        assert [r["name"] for r in rows] == ["Lahore", "Karachi"]
        assert rows[0]["category_ids"] is None and rows[0]["emergency_fee"] is None
        config = data(client.get("/api/v1/app/config/"))
        assert config["city"]["name"] == "Lahore"
        assert [c["id"] for c in config["cities"]] == [lahore.pk, karachi.pk]
        assert karachi_off.pk not in [c["id"] for c in config["cities"]]

    def test_urdu_names(self, client, karachi):
        rows = data(client.get("/api/v1/cities/", HTTP_ACCEPT_LANGUAGE="ur"))
        assert "کراچی" in [r["name"] for r in rows]

    def test_locate(self, client, lahore, karachi):
        found = data(client.get("/api/v1/cities/locate/", {"latitude": KARACHI[0], "longitude": KARACHI[1]}))
        assert found["served"] is True and found["city"]["id"] == karachi.pk
        missing = data(client.get("/api/v1/cities/locate/", {"latitude": MULTAN[0], "longitude": MULTAN[1]}))
        assert missing["served"] is False and missing["city"] is None and len(missing["cities"]) == 2
        assert client.get("/api/v1/cities/locate/", {"latitude": "95", "longitude": "1"}).status_code == 400

    def test_locate_without_cities_is_served(self, client):
        City.objects.all().delete()
        found = data(client.get("/api/v1/cities/locate/", {"latitude": MULTAN[0], "longitude": MULTAN[1]}))
        assert found["served"] is True and found["city"] is None

    def test_categories_for_a_city(self, client, category, karachi):
        plumber = ServiceCategory.objects.get(slug="plumber")
        all_ids = {c["id"] for c in data(client.get("/api/v1/services/categories/"))}
        assert {category.pk, plumber.pk} <= all_ids
        assert {c["id"] for c in data(client.get("/api/v1/services/categories/", {"city": karachi.pk}))} == all_ids
        karachi.categories.set([plumber])
        rows = data(client.get("/api/v1/services/categories/", {"city": karachi.pk}))
        assert [c["id"] for c in rows] == [plumber.pk]


@pytest.mark.django_db
class TestWorkers:
    def test_worker_base_must_be_in_a_city(self, worker, lahore):
        c = client_for(worker.user)
        resp = c.patch("/api/v1/workers/me/", {"base_latitude": MULTAN[0], "base_longitude": MULTAN[1]}, format="json")
        assert resp.status_code == 400
        me = data(c.patch("/api/v1/workers/me/", {"base_latitude": "31.520000", "base_longitude": "74.350000"},
                          format="json"))
        assert me["city_name"] == "Lahore"
        assert data(c.patch("/api/v1/workers/me/", {"bio": "Ten years of wiring"}, format="json"))["city_name"] == "Lahore"


@pytest.mark.django_db
class TestAdmin:
    URL = "/api/v1/admin/cities/"

    def test_only_admins(self, customer):
        assert client_for(customer).get(self.URL).status_code == 403

    def test_add_change_and_switch_off(self, admin_user, customer, category, lahore):
        c = client_for(admin_user)
        city = data(c.post(self.URL, {"name": " Karachi ", "name_ur": "کراچی", "latitude": KARACHI[0],
                                      "longitude": KARACHI[1], "radius_km": "45", "categories": [category.pk],
                                      "emergency_fee": "600"}, format="json"))
        assert city["name"] == "Karachi" and city["slug"] == "karachi" and city["categories"] == [category.pk]
        assert c.post(self.URL, {"name": "karachi", "latitude": "1", "longitude": "1"}, format="json").status_code == 400
        assert c.post(self.URL, {"name": "Tiny", "latitude": "1", "longitude": "1", "radius_km": "1"},
                      format="json").status_code == 400
        data(post_job(customer, category, *KARACHI))
        rows = {r["name"]: r for r in data(c.get(self.URL))}
        assert rows["Karachi"]["open_requests"] == 1 and rows["Karachi"]["total_requests"] == 1
        changed = data(c.patch(f"{self.URL}{city['id']}/", {"is_active": False, "categories": []}, format="json"))
        assert changed["is_active"] is False and changed["categories"] == []
        assert AuditLog.objects.filter(action=AuditLog.Action.CITY_CHANGED).count() == 2
        assert c.delete(f"{self.URL}{city['id']}/").status_code == 405
        assert post_job(customer, category, *KARACHI).status_code == 400

    def test_requests_filter_and_report_by_city(self, admin_user, customer, category, lahore, karachi):
        data(post_job(customer, category, *KARACHI))
        data(post_job(customer, category, "31.510000", "74.344000"))
        c = client_for(admin_user)
        rows = data(c.get("/api/v1/admin/requests/", {"city": karachi.pk}))["results"]
        assert len(rows) == 1 and rows[0]["city_name"] == "Karachi"
        report = data(c.get("/api/v1/admin/reports/"))
        assert "bookings_by_city" in report


@pytest.mark.django_db
def test_outside_area_message_in_urdu(customer, category, lahore):
    resp = client_for(customer).post("/api/v1/requests/", request_payload(category, lat=MULTAN[0], lng=MULTAN[1]),
                                     format="json", HTTP_ACCEPT_LANGUAGE="ur")
    assert "کام ناؤ ابھی اس علاقے میں نہیں" in resp.json()["error"]["message"]
