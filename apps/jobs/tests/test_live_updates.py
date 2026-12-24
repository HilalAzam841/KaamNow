"""Open apps are told to reload when a job or an offer changes (silent `refresh` events on ws/me/)."""
import pytest

from apps.jobs import live_updates
from apps.jobs.services import cancel_service_request
from apps.offers.services import accept_offer, reject_offer

pytestmark = pytest.mark.django_db


@pytest.fixture
def sent(monkeypatch):
    events = []
    monkeypatch.setattr(live_updates, "broadcast_to_user",
                        lambda user_id, event, data: events.append((user_id, event, data)))
    return events


def refreshes(sent, user, what=None):
    return [d for u, e, d in sent if u == user.pk and e == "refresh" and (what is None or d["what"] == what)]


def test_posting_a_job_refreshes_matching_workers_and_the_customer(sent, customer, make_worker, other_category,
                                                                  make_request):
    nearby = make_worker(name="Near")
    plumber = make_worker(name="Plumber", categories=[other_category])
    request = make_request(customer)
    assert refreshes(sent, nearby.user, "jobs")[0]["request_id"] == request.pk
    assert refreshes(sent, customer, "requests")
    assert not refreshes(sent, plumber.user), "only workers who could see the job"


def test_offer_changes_refresh_customer_and_worker(sent, customer, worker, make_request, make_offer):
    request = make_request(customer)
    sent.clear()
    offer = make_offer(worker, request)
    assert refreshes(sent, customer, "offers")[0]["offer_id"] == offer.pk
    assert refreshes(sent, worker.user, "offers")
    sent.clear()
    reject_offer(offer, customer, "Too expensive")
    assert refreshes(sent, worker.user, "offers")[0]["status"] == "rejected"


def test_booking_or_cancelling_refreshes_workers_who_offered(sent, customer, make_worker, make_request, make_offer):
    a, b = make_worker(name="A"), make_worker(name="B")
    request = make_request(customer)
    offer = make_offer(a, request)
    make_offer(b, request)
    sent.clear()
    accept_offer(offer, customer)
    assert any(d["what"] == "jobs" and d["request_id"] == request.pk for d in refreshes(sent, b.user))

    other = make_request(customer)
    make_offer(b, other)
    sent.clear()
    cancel_service_request(other, customer)
    assert refreshes(sent, b.user, "jobs")[0]["status"] == "cancelled"
