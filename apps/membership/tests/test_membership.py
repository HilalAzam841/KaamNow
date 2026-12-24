from datetime import timedelta
from decimal import Decimal

import pytest
from django.utils import timezone

from apps.billing import wallet
from apps.billing.models import LedgerEntry, Payment, PlatformSettings
from apps.dashboard.models import AuditLog
from apps.jobs.models import Booking, ServiceRequest
from apps.membership import services
from apps.membership.models import CustomerMembership, MembershipPlan
from apps.notifications.models import Notification
from apps.promotions.models import CreditEntry, PromoCode
from conftest import advance_to, client_for, data, jazzcash_callback, request_payload

URL = "/api/v1/membership/"
JC_CB = "/api/v1/payments/callbacks/jazzcash/"


@pytest.fixture
def plan(db):
    MembershipPlan.objects.all().delete()  # the starter plan from the data migration
    return MembershipPlan.objects.create(
        name="KaamNow Plus", name_ur="کام ناؤ پلس", price=Decimal("499"), duration_days=30,
        discount_percent=Decimal("10"), max_discount_per_job=Decimal("300"), covers_emergency_fee=True, priority=True,
    )


def buy(user, plan, method="jazzcash"):
    return client_for(user).post(URL, {"plan": plan.pk, "method": method}, format="json")


def pay_online(api, membership_id):
    payment = CustomerMembership.objects.get(pk=membership_id).payment
    assert api.post(JC_CB, jazzcash_callback(payment), format="multipart").status_code == 200


def member(user, plan, days=30):
    return CustomerMembership.objects.create(
        customer=user, plan=plan, amount=plan.price, status=CustomerMembership.Status.ACTIVE,
        starts_at=timezone.now(), ends_at=timezone.now() + timedelta(days=days))


def done_job(customer, worker, price="2000", **kw):
    from apps.jobs.services import confirm_completion_by_customer
    from apps.offers.services import accept_offer, create_offer

    category = worker.services.first().category
    job = data(client_for(customer).post("/api/v1/requests/", request_payload(category, **kw), format="json"))
    req = ServiceRequest.objects.get(pk=job["id"])
    offer = create_offer(worker, req, price=Decimal(price), estimated_arrival_minutes=30, message="Can come now")
    booking = advance_to(accept_offer(offer, customer), Booking.Status.IN_PROGRESS)
    return confirm_completion_by_customer(booking, customer)


@pytest.mark.django_db
class TestBuying:
    def test_starter_plan_exists(self, api):
        rows = data(api.get(f"{URL}plans/"))
        assert rows[0]["name"] == "KaamNow Plus" and rows[0]["covers_emergency_fee"] is False

    def test_plans_are_public_and_in_urdu(self, api, plan):
        MembershipPlan.objects.create(name="Old", price=Decimal("99"), is_active=False)
        rows = data(api.get(f"{URL}plans/"))
        assert [r["name"] for r in rows] == ["KaamNow Plus"]
        rows = data(api.get(f"{URL}plans/", HTTP_ACCEPT_LANGUAGE="ur"))
        assert rows[0]["name"] == "کام ناؤ پلس"

    def test_buy_pay_and_renew(self, api, customer, plan, gateways):
        assert data(client_for(customer).get(URL))["active"] is None
        assert buy(customer, plan, method="cash").status_code == 400
        body = data(buy(customer, plan))
        assert body["membership"]["status"] == "pending_payment" and body["checkout"]["url"]
        assert services.active_membership(customer) is None, "not before the payment is verified"

        pay_online(api, body["membership"]["id"])
        mine = data(client_for(customer).get(URL))
        assert mine["active"]["plan"]["name"] == "KaamNow Plus"
        first_end = CustomerMembership.objects.get(pk=body["membership"]["id"]).ends_at
        assert LedgerEntry.objects.filter(entry_type=LedgerEntry.EntryType.MEMBERSHIP_REVENUE,
                                          amount=Decimal("499")).exists()
        assert Notification.objects.filter(user=customer, title__contains="membership active").exists()

        renewal = data(buy(customer, plan))["membership"]
        pay_online(api, renewal["id"])
        renewed = CustomerMembership.objects.get(pk=renewal["id"])
        assert renewed.status == "active" and renewed.ends_at - first_end > timedelta(days=29), "days are added"
        assert CustomerMembership.objects.filter(customer=customer, status="active").count() == 1

        other = MembershipPlan.objects.create(name="Gold", price=Decimal("999"))
        r = buy(customer, other)
        assert r.status_code == 409 and r.json()["error"]["code"] == "membership_active"

    def test_workers_cannot_buy(self, worker, plan, gateways):
        assert buy(worker.user, plan).status_code == 403


@pytest.mark.django_db
class TestPerks:
    def test_discount_on_a_cash_job_paid_by_kaamnow(self, customer, worker, plan):
        member(customer, plan)
        booking = done_job(customer, worker, price="2000")
        c = client_for(customer)
        quote = data(c.post("/api/v1/promos/check/", {"booking": booking.pk}, format="json"))
        assert quote["member_plan"] == "KaamNow Plus"
        assert quote["member_discount"] == "200.00" and quote["amount"] == "1800.00"

        p = data(c.post("/api/v1/payments/", {"booking": booking.pk, "method": "cash"}, format="json"))
        assert p["amount"] == "1800.00" and p["discount_amount"] == "200.00" and p["member_discount"] == "200.00"
        data(client_for(worker.user).post(f"/api/v1/payments/{p['id']}/confirm/"))
        assert not CreditEntry.objects.filter(user=customer).exists(), "the member discount is not credit"
        commission = Booking.objects.get(pk=booking.pk).commission
        assert wallet.summary(worker)["commission_owed"] == commission.commission_amount - Decimal("200.00"), \
            "the worker took 200 less cash, so KaamNow owes them that"
        assert data(c.get(URL))["saved"] == "200.00"
        lines = data(c.get(f"/api/v1/payments/{p['id']}/receipt/"))["lines"]
        assert {"label": "Member discount", "amount": "-200.00"} in lines

    def test_cap_per_job_emergency_fee_and_promo_together(self, customer, worker, plan):
        PlatformSettings.objects.update(emergency_fee=Decimal("300"))
        member(customer, plan)
        booking = done_job(customer, worker, price="5000", is_emergency=True)
        fee = booking.emergency_fee
        assert fee > 0
        PromoCode.objects.create(code="EID", kind=PromoCode.Kind.FIXED, value=Decimal("100"))
        q = data(client_for(customer).post("/api/v1/promos/check/", {"booking": booking.pk, "promo_code": "EID"},
                                           format="json"))
        assert Decimal(q["member_discount"]) == Decimal("300") + fee, "10% capped at 300, plus the emergency fee"
        assert q["promo_discount"] == "100.00"
        assert Decimal(q["amount"]) == booking.total_amount - Decimal("400") - fee

    def test_no_discount_once_it_ends(self, customer, worker, plan):
        m = member(customer, plan)
        m.ends_at = timezone.now() - timedelta(minutes=1)
        m.save()
        booking = done_job(customer, worker)
        q = data(client_for(customer).post("/api/v1/promos/check/", {"booking": booking.pk}, format="json"))
        assert q["member_discount"] == "0.00" and q["member_plan"] == ""

    def test_priority_jobs_come_first_for_workers(self, make_customer, customer, worker, plan, category):
        from apps.jobs.services import open_requests_for_worker

        first = data(client_for(customer).post("/api/v1/requests/", request_payload(category), format="json"))
        vip = make_customer(full_name="Member")
        member(vip, plan)
        second = data(client_for(vip).post("/api/v1/requests/", request_payload(category), format="json"))
        assert second["is_priority"] is True and first["is_priority"] is False
        assert [r.pk for r in open_requests_for_worker(worker)][:2] == [second["id"], first["id"]]


@pytest.mark.django_db
class TestEndingAndAdmin:
    def test_reminds_then_expires(self, customer, plan):
        m = member(customer, plan, days=2)
        assert services.expire_and_remind() == {"expired": 0, "reminded": 1}
        assert services.expire_and_remind()["reminded"] == 0, "only once"
        assert Notification.objects.filter(user=customer, title="Your membership ends soon").exists()
        m.ends_at = timezone.now() - timedelta(seconds=1)
        m.save()
        assert services.expire_and_remind()["expired"] == 1
        m.refresh_from_db()
        assert m.status == "expired"
        assert Notification.objects.filter(user=customer, title="Your membership has ended").exists()

    def test_admin_plans_and_manual_activation(self, admin_user, customer, plan, gateways):
        c = client_for(admin_user)
        made = data(c.post("/api/v1/admin/membership-plans/", {
            "name": "Basic", "price": "299", "discount_percent": "5", "covers_emergency_fee": False,
        }, format="json"))
        assert made["members"] == 0 and made["duration_days"] == 30
        assert c.post("/api/v1/admin/membership-plans/", {"name": "Bad", "price": "100", "discount_percent": "60"},
                      format="json").status_code == 400
        data(c.patch(f"/api/v1/admin/membership-plans/{made['id']}/", {"is_active": False}, format="json"))
        assert AuditLog.objects.filter(action=AuditLog.Action.MEMBERSHIP_CHANGED).count() == 2

        pending = data(buy(customer, plan))["membership"]
        rows = data(c.get("/api/v1/admin/memberships/?status=pending_payment"))["results"]
        assert [r["id"] for r in rows] == [pending["id"]]
        done = data(c.post(f"/api/v1/admin/memberships/{pending['id']}/activate/"))
        assert done["status"] == "active" and done["activated_by"] == admin_user.pk
        assert Payment.objects.get(pk=done["payment"]).status == "failed"
        assert c.post(f"/api/v1/admin/memberships/{pending['id']}/activate/").status_code == 409
        other = data(c.get("/api/v1/admin/revenue/other/"))
        assert other["active_memberships"] == 1
