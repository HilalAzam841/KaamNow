import pytest

from apps.dashboard.models import AuditLog
from apps.helpchat.models import SupportConversation
from apps.notifications.models import Notification
from conftest import client_for, data

URL = "/api/v1/support-chat/"
ADMIN = "/api/v1/admin/support-chats/"


def send(user, body="My worker did not come"):
    return client_for(user).post(f"{URL}messages/", {"body": body}, format="json")


@pytest.mark.django_db
class TestUserSide:
    def test_no_chat_until_first_message(self, customer):
        assert data(client_for(customer).get(URL))["conversation"] is None
        assert data(client_for(customer).get(f"{URL}messages/"))["results"] == []

    def test_customer_writes_and_admins_are_told_once(self, customer, admin_user):
        r = send(customer)
        assert r.status_code == 201, r.content
        assert data(r)["from_staff"] is False
        send(customer, "Please call me")
        chat = SupportConversation.objects.get(user=customer)
        assert chat.status == "waiting" and chat.admin_unread == 2
        alerts = Notification.objects.filter(user=admin_user, type=Notification.Type.SUPPORT)
        assert alerts.count() == 1
        assert "Ayesha Khan" in alerts.get().title
        rows = data(client_for(customer).get(f"{URL}messages/"))["results"]
        assert [m["body"] for m in rows] == ["Please call me", "My worker did not come"]

    def test_worker_can_write_too(self, worker):
        assert send(worker.user).status_code == 201

    def test_empty_or_too_long_is_refused(self, customer):
        assert send(customer, "   ").status_code == 400
        assert send(customer, "x" * 2001).status_code == 400

    def test_admin_cannot_use_the_user_chat(self, admin_user):
        assert send(admin_user).status_code == 403

    def test_users_only_see_their_own_messages(self, customer, make_customer):
        send(customer)
        other = make_customer(full_name="Sara Ali")
        assert data(client_for(other).get(f"{URL}messages/"))["results"] == []

    def test_login_needed(self, api):
        assert api.get(URL).status_code == 401


@pytest.mark.django_db
class TestAdminSide:
    def test_reply_close_and_reopen(self, customer, worker, admin_user):
        send(customer)
        chat = SupportConversation.objects.get(user=customer)
        admin = client_for(admin_user)

        listed = data(admin.get(f"{ADMIN}?status=waiting"))["results"]
        assert [c["id"] for c in listed] == [chat.pk]
        assert listed[0]["user_name"] == "Ayesha Khan" and listed[0]["admin_unread"] == 1
        assert data(admin.get(f"{ADMIN}counts/"))["waiting"] == 1

        detail = data(admin.get(f"{ADMIN}{chat.pk}/"))
        assert detail["recent_jobs"] == []
        msgs = data(admin.get(f"{ADMIN}{chat.pk}/messages/"))["results"]
        assert len(msgs) == 1
        chat.refresh_from_db()
        assert chat.admin_unread == 0

        r = admin.post(f"{ADMIN}{chat.pk}/reply/", {"body": "Sorry, we are calling the worker now"}, format="json")
        assert r.status_code == 201, r.content
        assert data(r)["sender_name"] == "KaamNow support"
        chat.refresh_from_db()
        assert chat.status == "open" and chat.user_unread == 1
        assert Notification.objects.filter(user=customer, type=Notification.Type.SUPPORT,
                                           title="KaamNow support replied").exists()
        mine = data(client_for(customer).get(URL))["conversation"]
        assert mine["status"] == "open" and mine["user_unread"] == 1
        client_for(customer).post(f"{URL}read/")
        chat.refresh_from_db()
        assert chat.user_unread == 0

        assert admin.post(f"{ADMIN}{chat.pk}/close/").status_code == 200
        assert admin.post(f"{ADMIN}{chat.pk}/close/").status_code == 409
        assert AuditLog.objects.filter(action=AuditLog.Action.SUPPORT_CHAT_CLOSED).count() == 1
        assert data(admin.get(f"{ADMIN}?status=closed"))["results"][0]["id"] == chat.pk

        send(customer, "It happened again")
        chat.refresh_from_db()
        assert chat.status == "waiting" and chat.closed_at is None
        assert Notification.objects.filter(user=admin_user, type=Notification.Type.SUPPORT).count() == 2

    def test_detail_shows_recent_jobs(self, customer, worker, make_booking, admin_user):
        booking = make_booking(customer, worker)
        send(booking.customer)
        chat = SupportConversation.objects.get(user=booking.customer)
        jobs = data(client_for(admin_user).get(f"{ADMIN}{chat.pk}/"))["recent_jobs"]
        assert [j["id"] for j in jobs] == [booking.pk]
        # The worker's chat shows the same job, from their side.
        send(booking.worker.user)
        wchat = SupportConversation.objects.get(user=booking.worker.user)
        assert [j["id"] for j in data(client_for(admin_user).get(f"{ADMIN}{wchat.pk}/"))["recent_jobs"]] == [booking.pk]

    def test_waiting_chats_listed_first(self, make_customer, admin_user):
        a, b = make_customer(full_name="A"), make_customer(full_name="B")
        send(a)
        send(b)
        chat_a = SupportConversation.objects.get(user=a)
        client_for(admin_user).post(f"{ADMIN}{chat_a.pk}/reply/", {"body": "Done"}, format="json")
        rows = data(client_for(admin_user).get(ADMIN))["results"]
        assert [r["user_name"] for r in rows] == ["B", "A"]

    def test_only_admins(self, customer):
        assert client_for(customer).get(ADMIN).status_code == 403
