"""Admin Users screen: filter by service, city and area, and the counts behind it."""
from decimal import Decimal

import pytest

from apps.addresses.models import SavedAddress
from apps.cities.models import City
from apps.cities.user_location import refresh_all
from conftest import client_for, data

pytestmark = pytest.mark.django_db
U = "/api/v1/admin/users/"
PESHAWAR = (Decimal("34.015100"), Decimal("71.524900"))


@pytest.fixture
def peshawar(db):
    return City.objects.create(name="Peshawar", latitude=PESHAWAR[0], longitude=PESHAWAR[1], radius_km=Decimal("30"))


@pytest.fixture
def people(db, make_worker, make_customer, category, other_category, peshawar):
    lahore = City.objects.get(slug="lahore")
    elec = make_worker(name="Bilal", categories=[category])
    elec.service_area = "Gulberg, Lahore"
    elec.save()
    plumber = make_worker(name="Usman", categories=[other_category])
    plumber.service_area = "Johar Town, Lahore"
    plumber.save()
    pesh_elec = make_worker(name="Gul", categories=[category], lat=PESHAWAR[0], lng=PESHAWAR[1])
    pesh_elec.service_area = "Hayatabad, Peshawar"
    pesh_elec.save()
    cust = make_customer(full_name="Ayesha")
    SavedAddress.objects.create(user=cust, label="home", address="House 1", area="gulberg",
                                latitude=Decimal("31.51"), longitude=Decimal("74.34"), is_default=True)
    nowhere = make_customer(full_name="Sara")
    return dict(lahore=lahore, elec=elec, plumber=plumber, pesh_elec=pesh_elec, cust=cust, nowhere=nowhere)


def names(resp):
    return sorted(u["full_name"] for u in data(resp)["results"])


class TestUserPlace:
    def test_worker_and_customer_get_city_and_area(self, people, peshawar):
        for key in people:
            if key != "lahore":
                getattr(people[key], "refresh_from_db", lambda: None)()
        assert people["elec"].user.city == people["lahore"]
        assert people["elec"].user.area == "Gulberg"
        assert people["pesh_elec"].user.city == peshawar
        people["cust"].refresh_from_db()
        assert (people["cust"].city, people["cust"].area) == (people["lahore"], "gulberg")
        people["nowhere"].refresh_from_db()
        assert people["nowhere"].city is None

    def test_refresh_all_after_city_added(self, make_worker):
        w = make_worker(name="Far", lat=PESHAWAR[0], lng=PESHAWAR[1])
        w.user.refresh_from_db()
        assert w.user.city is None
        City.objects.create(name="Peshawar", latitude=PESHAWAR[0], longitude=PESHAWAR[1], radius_km=Decimal("30"))
        refresh_all()
        w.user.refresh_from_db()
        assert w.user.city.name == "Peshawar"


class TestUserFilters:
    def test_filter_by_service(self, admin_user, people):
        c = client_for(admin_user)
        assert names(c.get(U, {"category": "electrician"})) == ["Bilal", "Gul"]
        assert names(c.get(U, {"category": "plumber"})) == ["Usman"]

    def test_filter_by_city_and_area(self, admin_user, people, peshawar):
        c = client_for(admin_user)
        assert names(c.get(U, {"city": peshawar.pk})) == ["Gul"]
        assert names(c.get(U, {"city": people["lahore"].pk, "area": "GULBERG"})) == ["Ayesha", "Bilal"]
        assert names(c.get(U, {"city": "none", "role": "customer"})) == ["Sara"]
        assert names(c.get(U, {"city": people["lahore"].pk, "category": "electrician"})) == ["Bilal"]
        assert c.get(U, {"city": "abc"}).status_code == 400

    def test_list_shows_place_and_services(self, admin_user, people):
        row = next(u for u in data(client_for(admin_user).get(U, {"search": "Bilal"}))["results"])
        assert row["city_name"] == "Lahore" and row["area"] == "Gulberg" and row["services"] == ["Electrician"]


class TestUserStats:
    def test_counts(self, admin_user, people, peshawar):
        s = data(client_for(admin_user).get(U + "stats/"))
        assert (s["customers"], s["workers"]) == (2, 3)
        by_city = {c["name"]: c for c in s["cities"]}
        assert by_city["Lahore"]["workers"] == 2 and by_city["Lahore"]["customers"] == 1
        assert by_city["Peshawar"]["total"] == 1
        assert s["no_city"]["customers"] == 1
        assert {c["slug"]: c["workers"] for c in s["categories"] if c["workers"]} == {"electrician": 2, "plumber": 1}
        assert s["areas"] == []

    def test_counts_inside_a_city(self, admin_user, people):
        s = data(client_for(admin_user).get(U + "stats/", {"city": people["lahore"].pk}))
        assert (s["total"], s["workers"]) == (3, 2)
        areas = {a["area"].lower(): a for a in s["areas"]}
        assert areas["gulberg"]["total"] == 2 and areas["johar town"]["workers"] == 1
        assert {c["slug"]: c["workers"] for c in s["categories"] if c["workers"]} == {"electrician": 1, "plumber": 1}

    def test_counts_inside_an_area(self, admin_user, people):
        s = data(client_for(admin_user).get(U + "stats/", {"city": people["lahore"].pk, "area": "Johar Town"}))
        assert (s["total"], s["workers"]) == (1, 1)
        assert len(s["areas"]) == 2  # area list still covers the whole city
