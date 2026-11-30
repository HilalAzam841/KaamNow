from decimal import Decimal

import pytest

from apps.billing import wallet
from apps.billing.models import Commission, Payment
from apps.business.models import BusinessAccount, BusinessMember
from apps.dashboard.models import AuditLog
from apps.jobs.models import Booking
from conftest import advance_to, client_for, data, request_payload

URL = "/api/v1/business/"
ADMIN = "/api/v1/admin/businesses/"


def open_business(user, **kw):
    return client_for(user).post(URL, {"name": "Packages Mall Ltd", "email": "accounts@example.pk",
                                       "billing_address": "Walton Road, Lahore", "ntn": "1234567-8", **kw},
                                 format="json")


@pytest.fixture
def owner(make_customer):
    return make_customer(full_name="Sara Malik")


@pytest.fixture
def business(owner):
    data(open_business(owner))
    b = BusinessAccount.objects.get()
    b.status = BusinessAccount.Status.ACTIVE
    b.monthly_billing = True
    b.save()
    return b


def business_job(user, category, worker, price="2000", **kw):
    """A job booked for the business and completed."""
    from apps.jobs.services import confirm_completion_by_customer
    from apps.jobs.models import ServiceRequest
    from apps.offers.services import accept_offer, create_offer

    job = data(client_for(user).post("/api/v1/requests/", request_payload(category, for_business=True, **kw),
                                     format="json"))
    req = ServiceRequest.objects.get(pk=job["id"])
    offer = create_offer(worker, req, price=Decimal(price), estimated_arrival_minutes=30, message="I can come today")
    booking = advance_to(accept_offer(offer, user), Booking.Status.IN_PROGRESS)
    return confirm_completion_by_customer(booking, user)


def pay(user, booking, method="business"):
    return client_for(user).post("/api/v1/payments/", {"booking": booking.pk, "method": method}, format="json")


@pytest.mark.django_db
class TestAccountAndPeople:
    def test_open_then_admin_approves(self, owner, admin_user):
        body = data(open_business(owner))
        assert body["status"] == "pending" and body["my_role"] == "owner" and body["monthly_billing"] is False
        assert open_business(owner).status_code == 409
        c = client_for(admin_user)
        row = data(c.get(ADMIN))["results"][0]
        assert row["name"] == "Packages Mall Ltd" and row["owner_name"] == "Sara Malik"
        data(c.patch(f"{ADMIN}{row['id']}/", {"status": "active", "monthly_billing": True, "credit_limit": "100000"},
                     format="json"))
        b = BusinessAccount.objects.get()
        assert b.is_active and b.monthly_billing and b.credit_limit == Decimal("100000")
        assert AuditLog.objects.filter(action=AuditLog.Action.BUSINESS_CHANGED).exists()
        assert data(client_for(owner).get(URL))["status"] == "active"

    def test_workers_cannot_open_one(self, worker):
        assert open_business(worker.user).status_code == 403

    def test_add_people_by_phone(self, owner, business, make_customer, worker):
        staff, manager, other = make_customer(full_name="Ali"), make_customer(full_name="Hina"), make_customer()
        c = client_for(owner)
        local = "0" + staff.phone[3:]
        added = data(c.post(f"{URL}members/", {"phone": local}, format="json"))
        assert added["full_name"] == "Ali" and added["role"] == "staff"
        data(c.post(f"{URL}members/", {"phone": manager.phone, "role": "manager"}, format="json"))
        assert c.post(f"{URL}members/", {"phone": staff.phone}, format="json").status_code == 409
        assert c.post(f"{URL}members/", {"phone": "03009999999"}, format="json").json()["error"]["code"] == "user_not_found"
        assert c.post(f"{URL}members/", {"phone": worker.user.phone}, format="json").status_code == 400
        # staff cannot manage; managers cannot add managers
        assert client_for(staff).post(f"{URL}members/", {"phone": other.phone}, format="json").status_code == 403
        assert client_for(manager).post(f"{URL}members/", {"phone": other.phone, "role": "manager"},
                                        format="json").status_code == 403
        assert client_for(manager).post(f"{URL}members/", {"phone": other.phone}, format="json").status_code == 201
        assert data(client_for(staff).get(URL))["members"] == [], "staff do not see the people list"
        assert len(data(c.get(URL))["members"]) == 4
        m = BusinessMember.objects.get(user=other)
        assert c.delete(f"{URL}members/{m.pk}/").status_code == 204
        assert client_for(staff).post(f"{URL}leave/").status_code == 204
        assert client_for(owner).post(f"{URL}leave/").status_code == 400
        owner_m = BusinessMember.objects.get(user=owner)
        assert client_for(manager).delete(f"{URL}members/{owner_m.pk}/").status_code == 400

    def test_addresses(self, owner, business, make_customer):
        c = client_for(owner)
        a = data(c.post(f"{URL}addresses/", {"name": "Head office", "address": "12 Main Blvd, Gulberg",
                                              "area": "Gulberg", "latitude": "31.512000", "longitude": "74.345000"},
                        format="json"))
        assert data(c.patch(f"{URL}addresses/{a['id']}/", {"name": "HQ"}, format="json"))["name"] == "HQ"
        staff = make_customer()
        BusinessMember.objects.create(business=business, user=staff)
        assert len(data(client_for(staff).get(f"{URL}addresses/"))) == 1
        assert client_for(staff).post(f"{URL}addresses/", {"name": "x", "address": "y", "latitude": "31.5",
                                                            "longitude": "74.3"}, format="json").status_code == 403

    def test_no_business(self, customer):
        assert client_for(customer).get(URL).status_code == 404


@pytest.mark.django_db
class TestBookingAndBilling:
    def test_booking_needs_an_active_business(self, owner, customer, category):
        data(open_business(owner))
        resp = client_for(owner).post("/api/v1/requests/", request_payload(category, for_business=True), format="json")
        assert resp.status_code == 400 and resp.json()["error"]["code"] == "business_not_active"
        resp = client_for(customer).post("/api/v1/requests/", request_payload(category, for_business=True),
                                         format="json")
        assert resp.json()["error"]["code"] == "not_in_business"

    def test_book_at_a_business_address(self, owner, business, category):
        a = data(client_for(owner).post(f"{URL}addresses/", {"name": "Warehouse", "address": "Plot 4, Kot Lakhpat",
                                                              "latitude": "31.470000", "longitude": "74.330000"},
                                        format="json"))
        body = request_payload(category, business_address=a["id"])
        for key in ("latitude", "longitude", "address"):
            body.pop(key)
        job = data(client_for(owner).post("/api/v1/requests/", body, format="json"))
        assert job["business_name"] == "Packages Mall Ltd" and job["address"] == "Plot 4, Kot Lakhpat"

    def test_monthly_bill_flow(self, owner, business, make_customer, category, worker, admin_user):
        staff = make_customer(full_name="Ali")
        BusinessMember.objects.create(business=business, user=staff)
        b1 = business_job(staff, category, worker, "2000")
        b2 = business_job(owner, category, worker, "3000")
        shown = data(client_for(staff).get(f"/api/v1/bookings/{b1.pk}/"))["business"]
        assert shown == {"id": business.pk, "name": business.name, "monthly_billing": True}

        p1 = data(pay(staff, b1))
        assert p1["status"] == "completed" and p1["method"] == "business"
        commission = Commission.objects.get(booking=b1)
        assert commission.status == Commission.Status.COLLECTED and commission.paid_via == "business"
        assert wallet.summary(worker)["earnings_held"] == commission.worker_earning, "KaamNow owes the worker"
        data(pay(owner, b2))
        bal = data(client_for(owner).get(URL))["balance"]
        assert bal == {"unbilled": "5000.00", "unpaid": "0.00", "total": "5000.00"}

        staff_jobs = data(client_for(staff).get(f"{URL}jobs/"))
        assert len(staff_jobs) == 1, "staff see their own jobs"
        assert len(data(client_for(owner).get(f"{URL}jobs/"))) == 2
        assert client_for(staff).get(f"{URL}invoices/").status_code == 403

        c = client_for(admin_user)
        inv = data(c.post(f"{ADMIN}{business.pk}/invoice/", {}, format="json"))
        assert inv["amount"] == "5000.00" and inv["jobs_count"] == 2 and len(inv["lines"]) == 2
        assert {line["booked_by"] for line in inv["lines"]} == {"Ali", "Sara Malik"}
        assert c.post(f"{ADMIN}{business.pk}/invoice/", {}, format="json").json()["error"]["code"] == "nothing_to_bill"
        assert data(client_for(owner).get(URL))["balance"]["unpaid"] == "5000.00"
        mine = data(client_for(owner).get(f"{URL}invoices/"))
        assert mine[0]["number"] == inv["number"]
        assert len(data(client_for(owner).get(f"{URL}invoices/{inv['id']}/"))["lines"]) == 2

        paid = data(c.post(f"/api/v1/admin/business-invoices/{inv['id']}/mark-paid/", {"reference": "HBL-778"},
                           format="json"))
        assert paid["status"] == "paid" and paid["paid_reference"] == "HBL-778"
        assert c.post(f"/api/v1/admin/business-invoices/{inv['id']}/mark-paid/", {"reference": "x"},
                      format="json").status_code == 409
        assert data(client_for(owner).get(URL))["balance"]["total"] == "0.00"

    def test_credit_limit_and_monthly_billing_off(self, owner, business, category, worker):
        business.credit_limit = Decimal("2500")
        business.save()
        b1 = business_job(owner, category, worker, "2000")
        b2 = business_job(owner, category, worker, "1000")
        data(pay(owner, b1))
        resp = pay(owner, b2)
        assert resp.status_code == 409 and resp.json()["error"]["code"] == "business_credit_limit"
        assert data(pay(owner, b2, "cash"))["method"] == "cash", "they can still pay the worker directly"
        business.monthly_billing = False
        business.save()
        b3 = business_job(owner, category, worker, "500")
        assert pay(owner, b3).json()["error"]["code"] == "monthly_billing_off"

    def test_personal_jobs_cannot_go_on_the_bill(self, owner, business, completed_booking_factory, worker):
        b = completed_booking_factory(owner, worker)
        assert pay(owner, b).json()["error"]["code"] == "not_business_job"
        assert not Payment.objects.filter(method="business").exists()
