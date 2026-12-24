from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

import pytest
from django.utils import timezone

from apps.dashboard.progress import progress
from apps.jobs.models import Booking, ServiceRequest
from conftest import client_for, data

pytestmark = pytest.mark.django_db
URL = "/api/v1/admin/progress/"


def test_admins_only(customer, admin_user):
    assert client_for(customer).get(URL).status_code == 403
    assert client_for(admin_user).get(URL, {"period": "5y"}).status_code == 400


def test_days_are_filled_and_compared_with_the_period_before(admin_user, customer, make_request):
    for days_ago in (0, 0, 6, 7, 13, 14):
        req = make_request(customer)
        ServiceRequest.objects.filter(pk=req.pk).update(created_at=timezone.now() - timedelta(days=days_ago))
    body = data(client_for(admin_user).get(URL, {"period": "7d"}))
    assert body["unit"] == "day" and len(body["points"]) == 7
    assert [p["jobs_posted"] for p in body["points"]] == [1, 0, 0, 0, 0, 0, 2]
    assert body["points"][-1]["start"] == timezone.localdate().isoformat()
    assert body["totals"]["jobs_posted"] == 3 and body["previous"]["jobs_posted"] == 2
    assert body["totals"]["new_customers"] == 1


def test_completed_jobs_and_commission(admin_user, customer, worker, completed_booking_factory):
    booking = completed_booking_factory(customer, worker)
    body = data(client_for(admin_user).get(URL))
    assert len(body["points"]) == 30
    assert body["totals"]["completed_jobs"] == 1
    assert body["totals"]["commission"] == str(Booking.objects.get(pk=booking.pk).commission.commission_amount)


def test_months_compare_with_the_same_part_of_last_year(customer, make_request):
    def posted(y, m, d):
        req = make_request(customer)
        when = datetime(y, m, d, 0, 30, tzinfo=ZoneInfo("Asia/Karachi"))
        ServiceRequest.objects.filter(pk=req.pk).update(created_at=when)

    for day in ((2028, 2, 1), (2027, 3, 1), (2027, 2, 28), (2026, 3, 1), (2026, 2, 28)):
        posted(*day)
    result = progress("12m", today=date(2028, 2, 29))
    assert [p["start"] for p in result["points"]][:: 11] == ["2027-03-01", "2028-02-01"]
    assert result["points"][0]["jobs_posted"] == 1 and result["points"][-1]["jobs_posted"] == 1
    assert result["totals"]["jobs_posted"] == 2 and result["previous"]["jobs_posted"] == 2
