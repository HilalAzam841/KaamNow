"""Voice messages in the booking chat: private to the customer and the worker."""

from unittest import mock

import pytest
from django.core.files.uploadedfile import SimpleUploadedFile

from apps.chat.models import ChatMessage
from apps.voicenotes.models import MAX_BYTES
from conftest import client_for, data

pytestmark = pytest.mark.django_db

M4A = b"\x00\x00\x00\x18ftypM4A \x00\x00\x02\x00" + b"\x00" * 500
WEBM = b"\x1a\x45\xdf\xa3" + b"\x00" * 500


def voice(user, booking, content=WEBM, seconds=7):
    return client_for(user).post(
        f"/api/v1/bookings/{booking.pk}/messages/voice/",
        {"audio": SimpleUploadedFile("voice.webm", content, "audio/webm"), "seconds": seconds},
        format="multipart",
    )


def streamed(resp):
    return b"".join(resp.streaming_content)


class TestVoiceMessages:
    def test_send_and_play(self, customer, worker, make_booking):
        booking = make_booking(customer, worker)
        resp = voice(customer, booking)
        assert resp.status_code == 201
        body = data(resp)
        msg = ChatMessage.objects.get()
        assert body["body"] == "" and body["is_mine"] is True
        assert body["voice"] == {"seconds": 7, "content_type": "audio/webm",
                                 "url": f"/api/v1/bookings/{booking.pk}/messages/{msg.pk}/voice/"}
        assert msg.audio.name.startswith("chat_voice/") and msg.audio.name.endswith(".webm")
        # The worker sees it in the history and can play it.
        history = data(client_for(worker.user).get(f"/api/v1/bookings/{booking.pk}/messages/"))["results"]
        assert history[0]["voice"]["seconds"] == 7 and history[0]["is_mine"] is False
        res = client_for(worker.user).get(body["voice"]["url"])
        assert res.status_code == 200 and res["Content-Type"] == "audio/webm"
        assert "no-store" in res["Cache-Control"] and streamed(res) == WEBM

    def test_text_messages_have_no_voice(self, customer, worker, make_booking):
        booking = make_booking(customer, worker)
        resp = client_for(customer).post(f"/api/v1/bookings/{booking.pk}/messages/", {"body": "hi"})
        assert data(resp)["voice"] is None

    def test_worker_can_send_m4a(self, customer, worker, make_booking):
        booking = make_booking(customer, worker)
        assert data(voice(worker.user, booking, content=M4A))["voice"]["content_type"] == "audio/mp4"

    def test_outsiders_cannot_send_or_play(self, customer, worker, make_booking, make_customer, admin_user):
        booking = make_booking(customer, worker)
        url = data(voice(customer, booking))["voice"]["url"]
        for outsider in (make_customer(), admin_user):
            assert voice(outsider, booking).status_code == 404
            assert client_for(outsider).get(url).status_code == 404

    def test_rejects_bad_files(self, customer, worker, make_booking):
        booking = make_booking(customer, worker)
        assert voice(customer, booking, content=b"not audio at all").status_code == 400
        assert voice(customer, booking, content=WEBM + b"\x00" * MAX_BYTES).status_code == 400
        assert voice(customer, booking, seconds=0).status_code == 400
        assert voice(customer, booking, seconds=121).status_code == 400
        assert ChatMessage.objects.count() == 0

    def test_closed_chat(self, customer, worker, make_booking):
        booking = make_booking(customer, worker)
        client_for(customer).post(f"/api/v1/bookings/{booking.pk}/cancel/", {"reason": "Changed plans"})
        assert voice(customer, booking).status_code == 409

    def test_broadcast_and_push(self, customer, worker, make_booking, django_capture_on_commit_callbacks):
        booking = make_booking(customer, worker)
        with mock.patch("apps.chat.services.broadcast_to_booking") as bc, \
                mock.patch("apps.chat.services.push_only") as push, \
                django_capture_on_commit_callbacks(execute=True):
            voice(customer, booking)
        event = bc.call_args.args
        assert event[1] == "chat.message" and event[2]["voice"]["seconds"] == 7
        assert push.call_args.args[0] == worker.user
        assert "Voice message" in push.call_args.args[3]
