"""ws/me/: the user's own live notifications, so the app reacts at once without Firebase."""

import pytest
from asgiref.sync import sync_to_async
from channels.testing import WebsocketCommunicator
from rest_framework_simplejwt.tokens import AccessToken

from config.asgi import application

pytestmark = [pytest.mark.django_db(transaction=True), pytest.mark.asyncio]

ORIGIN = [(b"origin", b"http://localhost")]


def me(user=None, token=None):
    if user is not None:
        token = str(AccessToken.for_user(user))
    return WebsocketCommunicator(application, "/ws/me/" + (f"?token={token}" if token else ""), headers=ORIGIN)


async def next_notification(comm, timeout=3):
    """The next alert, skipping silent `refresh` events (apps.jobs.live_updates)."""
    while True:
        event = await comm.receive_json_from(timeout=timeout)
        if event.get("type") != "refresh":
            return event


async def test_needs_a_login():
    connected, code = await me().connect()
    assert not connected and code == 4401
    connected, code = await me(token="nope").connect()
    assert not connected and code == 4401


async def test_worker_hears_at_once_when_the_offer_is_accepted(customer, worker, make_request, make_offer):
    from apps.offers.services import accept_offer

    req = await sync_to_async(make_request)(customer)
    offer = await sync_to_async(make_offer)(worker, req, "1000")
    w = me(worker.user)
    assert (await w.connect())[0]
    c = me(customer)
    assert (await c.connect())[0]

    booking = await sync_to_async(accept_offer)(offer, customer)
    event = await next_notification(w)
    assert event["type"] == "notification"
    assert event["data"]["type"] == "offer_accepted"
    assert event["data"]["data"] == {"booking_id": booking.pk, "offer_id": offer.pk}
    assert event["data"]["title"] == "Offer accepted" and event["data"]["id"]
    # Only the worker's own alerts: the customer's app just reloads (the job is now booked).
    while not await c.receive_nothing(timeout=0.5):
        assert (await c.receive_json_from())["type"] == "refresh"

    await w.send_json_to({"type": "ping"})
    assert await next_notification(w) == {"type": "pong"}
    await w.disconnect()
    await c.disconnect()


async def test_other_bidders_hear_their_offer_closed(customer, worker, make_worker, make_request, make_offer):
    from apps.offers.services import accept_offer

    other = await sync_to_async(make_worker)(name="Kamran Ali")
    req = await sync_to_async(make_request)(customer)
    await sync_to_async(make_offer)(other, req, "900")
    offer = await sync_to_async(make_offer)(worker, req, "1000")
    o = me(other.user)
    assert (await o.connect())[0]
    await sync_to_async(accept_offer)(offer, customer)
    event = await next_notification(o)
    assert event["data"]["type"] == "offer_closed"
    await o.disconnect()
