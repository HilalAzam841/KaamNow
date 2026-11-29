"""Voice notes on jobs: only the customer and the booked worker can hear them."""

import pytest
from django.core.files.uploadedfile import SimpleUploadedFile

from apps.dashboard.models import AuditLog
from apps.voicenotes.models import MAX_BYTES, RequestVoiceNote
from apps.voicenotes.services import sniff
from conftest import client_for, data

pytestmark = pytest.mark.django_db

M4A = b"\x00\x00\x00\x18ftypM4A \x00\x00\x02\x00" + b"\x00" * 500
WEBM = b"\x1a\x45\xdf\xa3" + b"\x00" * 500


def voice_url(req):
    return f"/api/v1/requests/{req.pk}/voice-note/"


def upload(user, req, content=M4A, name="note.m4a", seconds=12):
    return client_for(user).post(voice_url(req), {"audio": SimpleUploadedFile(name, content, "audio/mp4"),
                                                  "seconds": seconds}, format="multipart")


def streamed(resp):
    return b"".join(resp.streaming_content)


class TestCustomer:
    def test_customer_adds_plays_replaces_and_removes(self, customer, make_request):
        req = make_request(customer)
        body = data(upload(customer, req))
        assert body == {"seconds": 12, "content_type": "audio/mp4", "url": voice_url(req)}
        note = RequestVoiceNote.objects.get(request=req)
        assert note.audio.name.startswith("voice_notes/") and note.audio.name.endswith(".m4a")
        res = client_for(customer).get(voice_url(req))
        assert res["Content-Type"] == "audio/mp4" and "no-store" in res["Cache-Control"]
        assert streamed(res) == M4A
        mine = data(client_for(customer).get(f"/api/v1/requests/{req.pk}/"))
        assert mine["voice_note"] == {"seconds": 12, "content_type": "audio/mp4", "url": voice_url(req)}

        # A new recording replaces the old one; the type comes from the bytes, not the name.
        assert data(upload(customer, req, WEBM, name="evil.exe", seconds=30))["content_type"] == "audio/webm"
        assert RequestVoiceNote.objects.filter(request=req).count() == 1
        assert RequestVoiceNote.objects.get(request=req).audio.name.endswith(".webm")

        assert client_for(customer).delete(voice_url(req)).status_code == 204
        assert not RequestVoiceNote.objects.filter(request=req).exists()
        assert client_for(customer).get(voice_url(req)).status_code == 404

    @pytest.mark.parametrize("content,seconds", [
        (b"MZ\x90\x00 this is not audio" + b"\x00" * 50, 10),
        (M4A, 0),
        (M4A, 121),
        (b"\x00\x00\x00\x18ftyp" + b"\x00" * (MAX_BYTES + 10), 10),
    ])
    def test_bad_uploads_are_refused(self, customer, make_request, content, seconds):
        req = make_request(customer)
        assert upload(customer, req, content, seconds=seconds).status_code == 400
        assert not RequestVoiceNote.objects.exists()

    def test_only_while_open_and_only_the_owner(self, customer, worker, make_request, make_customer, make_booking):
        req = make_request(customer)
        other = make_customer()
        assert upload(other, req).status_code == 404
        assert client_for(other).get(voice_url(req)).status_code == 404
        booking = make_booking(customer, worker)
        assert upload(customer, booking.request).status_code == 409


class TestBookedWorker:
    def test_only_the_booked_worker_hears_it(self, customer, worker, make_worker, make_request, make_offer):
        from apps.offers.services import accept_offer

        req = make_request(customer)
        upload(customer, req)
        bidder = make_worker(name="Kamran Ali")
        make_offer(bidder, req, "900")
        offer = make_offer(worker, req, "1000")

        # Bidding workers never get it: not in the job they see, and no way to download it.
        seen = client_for(bidder.user).get(f"/api/v1/requests/{req.pk}/")
        assert "voice" not in seen.content.decode()
        assert client_for(bidder.user).get(voice_url(req)).status_code == 404

        booking = accept_offer(offer, customer)
        url = f"/api/v1/bookings/{booking.pk}/voice-note/"
        b = data(client_for(worker.user).get(f"/api/v1/bookings/{booking.pk}/"))
        assert b["voice_note"] == {"seconds": 12, "content_type": "audio/mp4", "url": url}
        assert streamed(client_for(worker.user).get(url)) == M4A
        assert client_for(customer).get(url).status_code == 200
        assert client_for(bidder.user).get(url).status_code == 404
        assert client_for(bidder.user).get(voice_url(req)).status_code == 404

    def test_booking_without_a_note(self, customer, worker, make_booking):
        booking = make_booking(customer, worker)
        assert data(client_for(worker.user).get(f"/api/v1/bookings/{booking.pk}/"))["voice_note"] is None
        assert client_for(worker.user).get(f"/api/v1/bookings/{booking.pk}/voice-note/").status_code == 404


class TestAdmin:
    def test_admin_play_is_audited(self, customer, make_request, admin_user, worker):
        req = make_request(customer)
        upload(customer, req)
        url = f"/api/v1/admin/requests/{req.pk}/voice-note/"
        assert client_for(worker.user).get(url).status_code == 403
        assert streamed(client_for(admin_user).get(url)) == M4A
        assert AuditLog.objects.filter(action=AuditLog.Action.VOICE_NOTE_PLAYED, actor=admin_user).count() == 1


def test_sniff():
    assert sniff(M4A[:16]) == ("audio/mp4", "m4a")
    assert sniff(b"OggS\x00\x02") == ("audio/ogg", "ogg")
    assert sniff(WEBM[:16]) == ("audio/webm", "webm")
    assert sniff(b"RIFF\x24\x08\x00\x00WAVEfmt ") == ("audio/wav", "wav")
    assert sniff(b"ID3\x04\x00") == ("audio/mpeg", "mp3")
    assert sniff(b"\xff\xfb\x90\x00") == ("audio/mpeg", "mp3")
    assert sniff(b"<svg onload=x>") is None
