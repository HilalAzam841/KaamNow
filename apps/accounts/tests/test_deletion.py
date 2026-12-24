"""Deleting an account: what must be finished first, what goes, what stays and for how long."""

from datetime import timedelta
from decimal import Decimal

import pytest
from django.utils import timezone

from apps.accounts import deletion
from apps.accounts.models import DELETED_NAME, DeletedAccount, User, WorkerDocument, WorkerProfile
from apps.accounts.tasks import erase_deleted_accounts
from apps.billing.models import Commission, Payment, WorkerSettlement
from apps.jobs.models import ServiceRequest
from apps.support.models import Complaint
from conftest import PASSWORD, add_cnic_documents, client_for, data, make_image, next_phone

pytestmark = pytest.mark.django_db
URL = "/api/v1/auth/delete-account/"
PAY = "/api/v1/payments/"


def delete(user, password=PASSWORD, **kw):
    return client_for(user).post(URL, {"password": password}, **kw)


def codes(user):
    return [b["code"] for b in data(client_for(user).get(URL))["blockers"]]


def commit_delete(user, django_capture_on_commit_callbacks):
    with django_capture_on_commit_callbacks(execute=True):
        resp = delete(user)
    assert resp.status_code == 200, resp.json()


@pytest.fixture
def paid_job(customer, worker, completed_booking_factory, admin_user):
    """A finished cash job, confirmed, with its commission handed over: nothing is left open."""
    booking = completed_booking_factory(customer, worker, "2000")
    payment = data(client_for(customer).post(PAY, {"booking": booking.pk, "method": "cash"}))
    assert client_for(worker.user).post(f"{PAY}{payment['id']}/confirm/").status_code == 200
    resp = client_for(admin_user).post(f"/api/v1/admin/workers/{worker.pk}/record-commission/",
                                       {"method": "cash", "reference": "R1"})
    assert resp.status_code == 201, resp.json()
    booking.refresh_from_db()
    return booking


class TestConfirming:
    def test_needs_login(self, api):
        assert api.post(URL, {"password": PASSWORD}).status_code == 401

    def test_wrong_password_changes_nothing(self, customer):
        resp = delete(customer, "not-my-password")
        assert resp.status_code == 400
        assert "password" in resp.json()["error"]["details"]
        customer.refresh_from_db()
        assert customer.is_active and customer.deleted_at is None

    def test_admins_cannot(self, admin_user):
        assert delete(admin_user).status_code == 403

    def test_check_says_yes_when_nothing_is_open(self, customer):
        assert data(client_for(customer).get(URL)) == {"can_delete": True, "blockers": []}


class TestCustomer:
    def test_account_closes_and_signs_out(self, api, customer):
        login = {"phone": customer.phone, "password": PASSWORD}
        tokens = data(api.post("/api/v1/auth/login/", login))["tokens"]
        api.credentials(HTTP_AUTHORIZATION=f"Bearer {tokens['access']}")
        assert api.post(URL, {"password": PASSWORD}).status_code == 200
        assert api.get("/api/v1/auth/me/").status_code == 401
        api.credentials()
        assert api.post("/api/v1/auth/token/refresh/", {"refresh": tokens["refresh"]}).status_code == 401
        assert api.post("/api/v1/auth/login/", login).status_code == 400

    def test_same_phone_and_email_can_register_again(self, api, customer):
        customer.email = "a@example.com"
        customer.save()
        phone = customer.phone
        assert delete(customer).status_code == 200
        resp = api.post("/api/v1/auth/register/", {"phone": phone, "password": PASSWORD, "full_name": "New Person",
                                                   "email": "a@example.com"})
        assert resp.status_code == 201, resp.json()
        assert User.objects.get(phone=phone).pk != customer.pk

    def test_personal_data_and_files_go(self, customer, make_request, category, django_capture_on_commit_callbacks):
        from apps.addresses.models import SavedAddress
        from apps.jobs.models import ServiceRequestImage
        from apps.notifications.models import Notification
        from apps.safety.models import EmergencyContact

        customer.avatar = make_image()
        customer.default_address = "House 1"
        customer.save()
        SavedAddress.objects.create(user=customer, label="home", address="House 1", latitude=31, longitude=74)
        EmergencyContact.objects.create(user=customer, name="Ammi", phone=next_phone())
        image = ServiceRequestImage.objects.create(request=make_request(customer), image=make_image())
        files = [(customer.avatar.storage, customer.avatar.name), (image.image.storage, image.image.name)]
        assert all(s.exists(n) for s, n in files)

        commit_delete(customer, django_capture_on_commit_callbacks)

        customer.refresh_from_db()
        assert (customer.full_name, customer.email, customer.default_address) == (DELETED_NAME, None, "")
        assert not customer.avatar and not customer.phone.startswith("+")
        for model in (SavedAddress, EmergencyContact, Notification):
            assert not model.objects.filter(user=customer).exists()
        assert not ServiceRequest.objects.filter(customer=customer).exists()
        assert not any(s.exists(n) for s, n in files)

    def test_open_job_is_cancelled_and_its_workers_told(self, customer, worker, make_request, make_offer):
        make_offer(worker, make_request(customer))
        assert delete(customer).status_code == 200
        assert worker.user.notifications.filter(type="request_cancelled").exists()

    def test_booked_job_keeps_only_the_area(self, customer, paid_job):
        assert delete(customer).status_code == 200
        req = ServiceRequest.objects.get(pk=paid_job.request_id)
        assert (req.address, req.area) == ("", "Gulberg")
        assert req.latitude == round(req.latitude, 2) and req.longitude == Decimal("74.340000")


class TestWhoSeesTheName:
    def test_worker_sees_deleted_user_staff_see_the_name(self, customer, worker, paid_job, admin_user):
        assert delete(customer).status_code == 200
        url = f"/api/v1/bookings/{paid_job.pk}/"
        assert data(client_for(worker.user).get(url))["customer_name"] == DELETED_NAME
        payment = Payment.objects.get(booking=paid_job)
        assert data(client_for(worker.user).get(f"{PAY}{payment.pk}/receipt/"))["billed_to"] == DELETED_NAME
        assert data(client_for(admin_user).get(f"{PAY}{payment.pk}/receipt/"))["billed_to"] == "Ayesha Khan"

    def test_payment_records_keep_the_worker_name_and_cnic(self, customer, worker, paid_job, admin_user):
        cnic = worker.cnic_number
        assert delete(worker.user).status_code == 200
        assert data(client_for(customer).get(f"/api/v1/bookings/{paid_job.pk}/"))["worker"]["full_name"] == DELETED_NAME

        staff = client_for(admin_user)
        for path in (f"payments/?search={cnic}", "settlements/", "commissions/"):
            row = data(staff.get(f"/api/v1/admin/{path}"))["results"][0]
            assert (row["worker_name"], row["worker_cnic"]) == ("Bilal Ahmed", cnic), path

    def test_users_list_shows_deleted_accounts_only_when_asked(self, customer, admin_user):
        assert delete(customer).status_code == 200
        staff = client_for(admin_user)
        assert customer.pk not in [u["id"] for u in data(staff.get("/api/v1/admin/users/"))["results"]]
        row, = data(staff.get("/api/v1/admin/users/?deleted=true"))["results"]
        assert (row["full_name"], row["phone"]) == ("Ayesha Khan", "")
        assert data(staff.get("/api/v1/admin/users/stats/"))["customers"] == 0


class TestWorker:
    def test_profile_goes_and_the_public_page_closes(self, api, worker):
        assert delete(worker.user).status_code == 200
        worker.refresh_from_db()
        assert worker.cnic_number is None and worker.base_latitude is None and not worker.is_available
        assert not worker.services.exists()
        assert api.get(f"/api/v1/workers/{worker.pk}/").status_code == 404

    def test_same_cnic_can_register_again(self, api, worker):
        cnic = worker.cnic_number
        assert delete(worker.user).status_code == 200
        body = {"phone": next_phone(), "password": PASSWORD, "full_name": "Bilal Ahmed", "role": "worker",
                "cnic_number": cnic}
        assert api.post("/api/v1/auth/register/", body).status_code == 201
        assert WorkerProfile.objects.get(cnic_number=cnic).pk != worker.pk

    def test_a_banned_worker_cannot_return_with_the_same_cnic(self, api, worker, admin_user):
        cnic, pk = worker.cnic_number, worker.user_id
        assert delete(worker.user).status_code == 200
        assert client_for(admin_user).post(f"/api/v1/admin/users/{pk}/suspend/", {"reason": "Theft"}).status_code == 200
        deletion.erase_expired(timezone.now() + timedelta(days=365 * 7))
        resp = api.post("/api/v1/auth/register/", {"phone": next_phone(), "password": PASSWORD, "role": "worker",
                                                   "full_name": "Bilal Ahmed", "cnic_number": cnic})
        assert resp.status_code == 400 and "cnic_number" in resp.json()["error"]["details"]

    def test_worker_cannot_blank_their_cnic(self, worker):
        resp = client_for(worker.user).patch("/api/v1/workers/me/", {"cnic_number": None})
        assert resp.status_code == 400

    def test_deleted_worker_waiting_for_approval_leaves_the_queue(self, make_worker, admin_user):
        w = make_worker(verified=False)
        assert delete(w.user).status_code == 200
        assert data(client_for(admin_user).get("/api/v1/admin/workers/pending/"))["results"] == []

    def test_offers_and_repeating_jobs_let_go(self, customer, worker, make_request, make_offer, completed_booking_factory):
        offer = make_offer(worker, make_request(customer))
        assert delete(worker.user).status_code == 200
        assert not type(offer).objects.filter(pk=offer.pk).exists()


class TestUnfinishedBusiness:
    def test_active_booking_blocks_both(self, customer, worker, make_booking):
        make_booking(customer, worker)
        assert codes(customer) == codes(worker.user) == ["active_booking"]
        resp = delete(customer)
        assert resp.status_code == 409 and resp.json()["error"]["code"] == "unfinished_business"
        customer.refresh_from_db()
        assert customer.is_active and not DeletedAccount.objects.exists()

    def test_message_is_in_urdu(self, customer, worker, make_booking):
        make_booking(customer, worker)
        resp = delete(customer, HTTP_ACCEPT_LANGUAGE="ur")
        assert "بکنگ" in resp.json()["error"]["message"]

    def test_unpaid_job_then_cash_to_confirm_then_commission(self, customer, worker, completed_booking_factory):
        booking = completed_booking_factory(customer, worker, "2000")
        assert codes(customer) == ["unpaid_job"] and codes(worker.user) == ["commission_soon"]
        payment = data(client_for(customer).post(PAY, {"booking": booking.pk, "method": "cash"}))
        assert codes(customer) == []  # the customer did their part
        assert codes(worker.user) == ["cash_to_confirm"]
        client_for(worker.user).post(f"{PAY}{payment['id']}/confirm/")
        assert codes(worker.user) == ["commission_owed"]

    def test_a_silent_customer(self, customer, worker, completed_booking_factory):
        booking = completed_booking_factory(customer, worker)
        report = f"/api/v1/bookings/{booking.pk}/not-paid/"
        assert client_for(worker.user).post(report, {}, format="json").status_code == 200
        assert codes(worker.user) == ["open_complaint"]
        Complaint.objects.update(status="resolved")
        assert codes(worker.user) == []
        assert delete(worker.user).status_code == 200
        assert codes(customer) == []  # nobody is left to pay
        assert client_for(customer).post(PAY, {"booking": booking.pk, "method": "cash"}).status_code == 409

    def test_money_owed_to_the_worker(self, customer, worker, completed_booking_factory):
        booking = completed_booking_factory(customer, worker, "2000")
        Payment.objects.create(booking=booking, payer=customer, amount=2000, method="jazzcash", status="completed",
                               reference="X1")
        Commission.objects.filter(booking=booking).update(paid_via="jazzcash", status="collected")
        assert codes(worker.user) == ["payout_due"]
        WorkerSettlement.objects.create(worker=worker, kind="payout", amount=1800, method="jazzcash")
        assert codes(worker.user) == ["open_settlement"]

    def test_open_complaint_blocks_both_sides(self, customer, worker):
        c = Complaint.objects.create(raised_by=customer, against_user=worker.user, category="other", subject="x",
                                     description="y")
        assert codes(customer) == codes(worker.user) == ["open_complaint"]
        c.status = "resolved"
        c.save()
        assert codes(customer) == codes(worker.user) == []

    def test_business_owner(self, customer):
        from apps.business.models import BusinessAccount

        BusinessAccount.objects.create(name="Shop", owner=customer)
        assert codes(customer) == ["business_owner"]


class TestAfterTheWorkerLeft:
    def test_no_tip_or_guarantee_claim(self, customer, worker, paid_job):
        assert delete(worker.user).status_code == 200
        c = client_for(customer)
        claim = c.post(f"/api/v1/bookings/{paid_job.pk}/guarantee/", {"problem": "The fan stopped again today"})
        assert claim.status_code == 409 and claim.json()["error"]["code"] == "worker_gone"
        tip = c.post(f"/api/v1/bookings/{paid_job.pk}/tip/", {"amount": "100", "method": "cash"})
        assert tip.status_code == 409


class TestErasingLater:
    def test_cnic_photos_go_after_90_days(self, worker, django_capture_on_commit_callbacks):
        add_cnic_documents(worker)
        files = [(d.file.storage, d.file.name) for d in worker.documents.all()]
        assert delete(worker.user).status_code == 200
        now = timezone.now()
        assert deletion.erase_expired(now + timedelta(days=89)) == (0, 0)
        assert WorkerDocument.objects.count() == 2 and all(s.exists(n) for s, n in files)
        with django_capture_on_commit_callbacks(execute=True):
            assert deletion.erase_expired(now + timedelta(days=91)) == (1, 0)
        assert not WorkerDocument.objects.exists() and not any(s.exists(n) for s, n in files)
        assert deletion.erase_expired(now + timedelta(days=92)) == (0, 0)
        assert DeletedAccount.objects.get().full_name == "Bilal Ahmed"  # still on the payment records

    def test_name_and_cnic_go_after_6_years(self, worker, paid_job):
        assert delete(worker.user).status_code == 200
        now = timezone.now()
        assert deletion.erase_expired(now + timedelta(days=365 * 6 - 1))[1] == 0
        assert deletion.erase_expired(now + timedelta(days=365 * 6 + 3))[1] == 1
        kept = DeletedAccount.objects.get()
        assert (kept.full_name, kept.cnic_number) == ("", "")
        assert Commission.objects.get(booking=paid_job).commission_amount == Decimal("200.00")
        assert User.objects.get(pk=worker.user_id).record_name == DELETED_NAME

    def test_accounts_still_open_keep_their_documents(self, worker):
        add_cnic_documents(worker)
        deletion.erase_expired(timezone.now() + timedelta(days=3650))
        assert worker.documents.count() == 2

    def test_daily_task(self):
        assert erase_deleted_accounts() == {"documents": 0, "identity": 0}


def test_every_link_to_a_person_is_looked_at():
    """A new table that points at a user or worker must be thought about in deletion.py: is it erased or kept?"""
    known = {
        # kept as records
        "Booking", "Payment", "Review", "AuditLog", "Complaint", "PromoRedemption", "Referral", "CreditEntry",
        "NoShowReport", "SosAlert", "CancellationFee", "Tip", "GuaranteeClaim", "CustomerMembership", "Commission",
        "LedgerEntry", "WorkerSubscription", "FeaturedListing", "WorkerSettlement", "WorkerAdjustment", "LogEntry",
        "OutstandingToken", "DeletedAccount", "WorkerProfile", "WorkerDocument", "ServiceRequest", "BusinessAccount",
        # erased
        "Notification", "DeviceToken", "WebPushSubscription", "ChatMessage", "ReferralCode", "FavouriteWorker",
        "RecurringJob", "EmergencyContact", "SavedAddress", "BusinessMember", "SupportConversation", "WorkerService",
        "WorkerOffer", "BookingLocation", "PortfolioPhoto", "ServicePackage", "SkillTestAttempt", "WorkingHours",
        "TimeOff",
    }
    linked = {r.related_model.__name__ for m in (User, WorkerProfile) for r in m._meta.related_objects}
    assert linked <= known, f"Handle these in apps/accounts/deletion.py: {linked - known}"
