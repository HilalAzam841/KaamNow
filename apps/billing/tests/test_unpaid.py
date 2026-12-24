"""The 10% on finished jobs nobody recorded a payment for."""

from datetime import timedelta
from decimal import Decimal

import pytest
from django.utils import timezone

from apps.billing import unpaid, wallet
from apps.billing.models import Commission, Payment, WorkerAdjustment
from apps.billing.tasks import charge_finished_jobs
from apps.jobs.models import Booking
from apps.jobs.services import cancel_booking
from apps.notifications.models import Notification
from apps.support.models import Complaint
from conftest import client_for, data, jazzcash_callback

pytestmark = pytest.mark.django_db

PAY = "/api/v1/payments/"
JC_CB = "/api/v1/payments/callbacks/jazzcash/"


def owes(worker):
    return -wallet.balance_of(worker)


def make_old(booking, hours=25):
    Booking.objects.filter(pk=booking.pk).update(completed_at=timezone.now() - timedelta(hours=hours))


@pytest.fixture
def job(customer, worker, completed_booking_factory):
    """Finished 25 hours ago for Rs 2,000; nobody recorded a payment."""
    booking = completed_booking_factory(customer, worker, "2000")
    make_old(booking)
    return booking


def report(user, booking, **body):
    return client_for(user).post(f"/api/v1/bookings/{booking.pk}/not-paid/", body, format="json")


def commission_of(user, booking):
    return data(client_for(user).get(f"/api/v1/bookings/{booking.pk}/"))["commission"]


def pay_cash(customer, worker, booking):
    payment = data(client_for(customer).post(PAY, {"booking": booking.pk, "method": "cash"}))
    assert client_for(worker.user).post(f"{PAY}{payment['id']}/confirm/").status_code == 200


class TestCharging:
    def test_after_24_hours_and_only_once(self, worker, job):
        make_old(job, hours=23)
        assert charge_finished_jobs() == 0 and owes(worker) == 0
        assert commission_of(worker.user, job)["added_at"] is not None
        make_old(job)
        assert charge_finished_jobs() == 1 and owes(worker) == Decimal("200.00")
        assert charge_finished_jobs() == 0 and owes(worker) == Decimal("200.00")
        note = Notification.objects.get(user=worker.user, title="Commission added")
        assert "Rs. 200" in note.body or "Rs 200" in note.body
        assert commission_of(worker.user, job)["added_at"] is None

    def test_not_confirming_the_cash_does_not_avoid_it(self, customer, worker, job):
        payment = data(client_for(customer).post(PAY, {"booking": job.pk, "method": "cash"}))
        assert charge_finished_jobs() == 1 and owes(worker) == Decimal("200.00")
        client_for(worker.user).post(f"{PAY}{payment['id']}/confirm/")  # confirming later adds nothing
        assert owes(worker) == Decimal("200.00")
        assert Commission.objects.get(booking=job).payment_assumed is False

    def test_a_cancelled_job_owes_nothing(self, customer, worker, make_booking):
        booking = make_booking(customer, worker)
        cancel_booking(booking, worker.user, "Changed my mind")
        assert unpaid.charge_finished_jobs(timezone.now() + timedelta(days=30)) == 0
        assert owes(worker) == 0 and not Commission.objects.exists()

    def test_waits_for_an_online_payment(self, customer, worker, job, gateways):
        body = data(client_for(customer).post(PAY, {"booking": job.pk, "method": "jazzcash"}))
        assert charge_finished_jobs() == 0
        Payment.objects.filter(pk=body["id"]).update(status=Payment.Status.DISPUTED)
        assert charge_finished_jobs() == 0
        Payment.objects.filter(pk=body["id"]).update(status=Payment.Status.FAILED)
        assert charge_finished_jobs() == 1


class TestPaidLater:
    def _online(self, api, customer, job):
        body = data(client_for(customer).post(PAY, {"booking": job.pk, "method": "jazzcash"}))
        payment = Payment.objects.get(pk=body["id"])
        assert api.post(JC_CB, jazzcash_callback(payment), format="multipart").status_code == 200

    def test_online_before_the_worker_settled(self, api, customer, worker, job, gateways):
        charge_finished_jobs()
        self._online(api, customer, job)
        assert wallet.balance_of(worker) == Decimal("1800.00")

    def test_online_after_the_worker_settled(self, api, customer, worker, admin_user, job, gateways):
        charge_finished_jobs()
        wallet.record_commission_received(worker, admin_user, method="cash", reference="R1")
        self._online(api, customer, job)
        # Paid 200 already, so all 2,000 is theirs: 1,800 in the end, the same as above.
        assert wallet.balance_of(worker) == Decimal("2000.00")

    def test_cash_after_the_worker_settled(self, customer, worker, admin_user, job):
        charge_finished_jobs()
        wallet.record_commission_received(worker, admin_user, method="cash", reference="R1")
        pay_cash(customer, worker, job)
        assert owes(worker) == 0 and not WorkerAdjustment.objects.exists()


class TestNotPaid:
    def test_report_stops_it_until_kaamnow_decides(self, customer, worker, admin_user, job):
        assert commission_of(worker.user, job)["can_report_not_paid"] is True
        resp = report(worker.user, job, note="He said he will pay next week")
        assert resp.status_code == 200, resp.json()
        c = data(resp)["commission"]
        assert (c["not_paid_report"], c["can_report_not_paid"], c["added_at"]) == ("open", False, None)
        assert charge_finished_jobs() == 0 and owes(worker) == 0
        assert Notification.objects.filter(user=customer, title="Please pay for your job").exists()

        admin = client_for(admin_user)
        row = data(admin.get("/api/v1/admin/complaints/"))["results"][0]
        assert row["holds_commission"] is True and row["description"] == "He said he will pay next week"
        admin.post(f"/api/v1/admin/complaints/{row['id']}/status/", {"status": "rejected", "resolution": "He paid"})
        assert Complaint.objects.get().status == "rejected"
        assert charge_finished_jobs() == 1 and owes(worker) == Decimal("200.00")
        assert report(worker.user, job).status_code == 409  # one report per job

    def test_agreed_report_keeps_it_off_until_paid(self, customer, worker, job):
        report(worker.user, job)
        Complaint.objects.update(status="resolved")
        assert charge_finished_jobs() == 0 and owes(worker) == 0
        pay_cash(customer, worker, job)
        assert owes(worker) == Decimal("200.00")

    def test_report_after_it_was_added_takes_it_off(self, worker, job):
        charge_finished_jobs()
        assert report(worker.user, job).status_code == 200
        assert owes(worker) == 0

    def test_payment_closes_the_report(self, customer, worker, job):
        report(worker.user, job)
        pay_cash(customer, worker, job)
        assert Complaint.objects.get().status == "resolved" and owes(worker) == Decimal("200.00")

    def test_who_and_when(self, customer, worker, make_worker, make_customer, make_booking, admin_user, job):
        assert report(customer, job).status_code == 403
        assert report(make_worker().user, job).status_code == 404
        assert report(worker.user, make_booking(make_customer(), worker)).status_code == 409  # not finished
        pay_cash(customer, worker, job)
        assert commission_of(worker.user, job)["can_report_not_paid"] is False
        assert report(worker.user, job).status_code == 409

    def test_not_once_it_is_settled(self, worker, admin_user, job):
        charge_finished_jobs()
        wallet.record_commission_received(worker, admin_user, method="cash", reference="R1")
        assert report(worker.user, job).status_code == 409
