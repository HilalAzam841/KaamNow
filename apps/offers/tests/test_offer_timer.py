"""The customer has a few minutes to answer a worker's offer; after that it disappears."""

from datetime import timedelta

import pytest
from django.utils import timezone

from apps.billing.models import PlatformSettings
from apps.jobs.models import Booking
from apps.notifications.models import Notification
from apps.offers.models import WorkerOffer
from apps.offers.tasks import expire_offers
from conftest import client_for, data

pytestmark = pytest.mark.django_db
OFFER = {"price": "1000", "estimated_arrival_minutes": 30}


@pytest.fixture
def sent(customer, worker, make_request):
    """An offer sent through the API: (request, offer, customer client, worker client)."""
    req = make_request(customer)
    c, w = client_for(customer), client_for(worker.user)
    offer = WorkerOffer.objects.get(pk=data(w.post(f"/api/v1/requests/{req.pk}/offers/", OFFER))["id"])
    return req, offer, c, w


def run_out(offer):
    WorkerOffer.objects.filter(pk=offer.pk).update(expires_at=timezone.now() - timedelta(seconds=1))


def listed(client, req):
    return data(client.get(f"/api/v1/requests/{req.pk}/offers/"))["results"]


def test_new_offer_has_three_minutes(sent):
    req, _, c, _ = sent
    assert 175 <= listed(c, req)[0]["expires_in_seconds"] <= 180


def test_unanswered_offer_disappears_and_the_worker_is_told_once(sent):
    req, offer, c, w = sent
    run_out(offer)
    assert data(c.get(f"/api/v1/requests/{req.pk}/"))["offers_count"] == 0
    assert listed(c, req) == []
    assert listed(c, req) == []
    mine = data(w.get("/api/v1/offers/"))["results"]
    assert mine[0]["status"] == "expired" and mine[0]["expires_in_seconds"] is None
    assert Notification.objects.filter(user=offer.worker.user, title="Offer expired").count() == 1


def test_late_answers_are_refused(sent):
    _, offer, c, w = sent
    for client, action, body in ((c, "accept", {}), (c, "negotiate", {"amount": "900"}), (w, "reject", {})):
        WorkerOffer.objects.filter(pk=offer.pk).update(status="pending")
        run_out(offer)
        assert client.post(f"/api/v1/offers/{offer.pk}/{action}/", body).status_code == 409
    assert not Booking.objects.exists()


def test_accept_checks_the_timer_itself(sent, customer):
    from apps.common.exceptions import ConflictError
    from apps.offers.services import accept_offer

    _, offer, _, _ = sent
    run_out(offer)
    with pytest.raises(ConflictError):
        accept_offer(offer, customer)


def test_worker_can_send_an_expired_offer_again(sent):
    req, offer, c, w = sent
    url = f"/api/v1/requests/{req.pk}/offers/"
    assert w.post(url, OFFER).status_code == 409, "still waiting for the customer"
    run_out(offer)
    again = w.post(url, {**OFFER, "price": "900"})
    assert again.status_code == 201, again.json()
    assert data(again)["id"] == offer.pk
    [shown] = listed(c, req)
    assert shown["current_price"] == shown["initial_price"] == "900.00"
    assert shown["expires_in_seconds"] > 170
    assert c.post(f"/api/v1/offers/{offer.pk}/accept/").status_code == 201


def test_rejected_offer_cannot_be_sent_again(sent):
    req, offer, c, w = sent
    c.post(f"/api/v1/offers/{offer.pk}/reject/")
    assert w.post(f"/api/v1/requests/{req.pk}/offers/", OFFER).status_code == 409


def test_timer_stops_for_the_worker_and_restarts_for_the_customer(sent):
    req, offer, c, w = sent
    url = f"/api/v1/offers/{offer.pk}/negotiate/"
    assert data(c.post(url, {"amount": "800"}))["offer"]["expires_in_seconds"] is None
    WorkerOffer.objects.filter(pk=offer.pk).update(updated_at=timezone.now() - timedelta(hours=1))
    assert expire_offers() == 0
    assert data(w.post(url, {"amount": "900"}))["offer"]["expires_in_seconds"] > 170
    c.post(url, {"amount": "850"})
    assert data(w.post(url, {"action": "agree"}))["offer"]["expires_in_seconds"] > 170


def test_admin_changes_or_turns_off_the_timer(sent, admin_user, customer, make_worker, make_request):
    client = client_for(admin_user)
    assert client.patch("/api/v1/admin/settings/", {"offer_expiry_minutes": 2}).status_code == 200
    req = make_request(customer)
    first = client_for(make_worker().user).post(f"/api/v1/requests/{req.pk}/offers/", OFFER)
    assert 115 <= data(first)["expires_in_seconds"] <= 120
    client.patch("/api/v1/admin/settings/", {"offer_expiry_minutes": 0})
    assert PlatformSettings.load().offer_expiry_minutes == 0
    second = client_for(make_worker().user).post(f"/api/v1/requests/{req.pk}/offers/", OFFER)
    assert data(second)["expires_in_seconds"] is None


def test_background_task_expires_only_what_is_due(sent, make_worker, make_offer):
    req, offer, _, _ = sent
    old = make_offer(make_worker(), req)  # sent before timers existed: no deadline
    run_out(offer)
    assert expire_offers() == 1
    old.refresh_from_db()
    assert old.status == "pending"
