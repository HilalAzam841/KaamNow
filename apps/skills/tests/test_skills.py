from datetime import timedelta

import pytest
from django.utils import timezone

from apps.billing.models import PlatformSettings
from apps.catalog.models import ServiceCategory
from apps.dashboard.models import AuditLog
from apps.notifications.models import Notification
from apps.skills.models import SkillQuestion, SkillTestAttempt
from conftest import add_cnic_documents, client_for, data

URL = "/api/v1/workers/me/skill-tests/"
ADMIN = "/api/v1/admin/"


def add_questions(category, n=5):
    return [SkillQuestion.objects.create(category=category, text=f"Question {i}?", text_ur=f"سوال {i}؟",
                                         choices=["A", "B", "C", "D"], choices_ur=["الف", "ب", "ج", "د"],
                                         correct_choice=i % 4)
            for i in range(n)]


def right_answers(attempt_json):
    by_id = SkillQuestion.objects.in_bulk([q["id"] for q in attempt_json["questions"]])
    return [by_id[q["id"]].correct_choice for q in attempt_json["questions"]]


@pytest.fixture
def pending(make_worker):
    w = make_worker(verified=False)
    add_cnic_documents(w)
    return w


def start(worker, category):
    return client_for(worker.user).post(f"{URL}start/", {"category": category.pk}, format="json")


def submit(worker, attempt_id, answers):
    return client_for(worker.user).post(f"{URL}{attempt_id}/submit/", {"answers": answers}, format="json")


@pytest.mark.django_db
class TestTakingTheTest:
    def test_no_questions_means_no_test_and_approval_as_before(self, pending, admin_user):
        body = data(client_for(pending.user).get(URL))
        assert body["enabled"] is True and body["tests"] == []
        assert data(client_for(pending.user).get("/api/v1/workers/me/"))["skill_tests_missing"] == []
        assert client_for(admin_user).post(f"{ADMIN}workers/{pending.pk}/verify/").status_code == 200

    def test_pass_then_admin_can_approve(self, pending, category, admin_user):
        add_questions(category, 8)
        me = data(client_for(pending.user).get("/api/v1/workers/me/"))
        assert me["skill_tests_missing"] == [{"id": category.pk, "name": category.name}]
        resp = client_for(admin_user).post(f"{ADMIN}workers/{pending.pk}/verify/")
        assert resp.status_code == 409 and resp.json()["error"]["code"] == "skill_test_pending"

        attempt = data(start(pending, category))
        assert attempt["total"] == 5 and len(attempt["questions"]) == 5
        assert "correct_choice" not in attempt["questions"][0]
        assert data(start(pending, category))["id"] == attempt["id"], "starting again carries on the same test"
        assert data(client_for(pending.user).get(URL))["tests"][0]["status"] == "in_progress"

        answers = right_answers(attempt)
        answers[0] = (answers[0] + 1) % 4  # one wrong: 4/5 = 80%
        result = data(submit(pending, attempt["id"], answers))
        assert result["passed"] is True and result["correct"] == 4 and result["percent"] == 80
        assert result["questions"] == []
        assert Notification.objects.filter(user=admin_user, title="New worker waiting for approval").exists()
        row = data(client_for(pending.user).get(URL))["tests"][0]
        assert row["status"] == "passed" and row["percent"] == 80
        assert start(pending, category).json()["error"]["code"] == "already_passed"
        admin_view = data(client_for(admin_user).get(f"{ADMIN}workers/{pending.pk}/"))
        assert admin_view["skill_tests"][0]["status"] == "passed"
        assert client_for(admin_user).post(f"{ADMIN}workers/{pending.pk}/verify/").status_code == 200

    def test_fail_waits_before_retry(self, pending, category):
        add_questions(category)
        attempt = data(start(pending, category))
        wrong = [(a + 1) % 4 for a in right_answers(attempt)]
        result = data(submit(pending, attempt["id"], wrong))
        assert result["passed"] is False and result["correct"] == 0 and result["retry_at"]
        assert submit(pending, attempt["id"], wrong).json()["error"]["code"] == "already_submitted"
        resp = start(pending, category)
        assert resp.status_code == 409 and resp.json()["error"]["code"] == "retry_later"
        row = data(client_for(pending.user).get(URL))["tests"][0]
        assert row["status"] == "failed" and row["retry_at"]
        SkillTestAttempt.objects.update(submitted_at=timezone.now() - timedelta(hours=25))
        assert start(pending, category).status_code == 201

    def test_no_wait_when_retry_hours_is_zero(self, pending, category):
        PlatformSettings.objects.filter(pk=PlatformSettings.load().pk).update(skill_test_retry_hours=0)
        add_questions(category)
        attempt = data(start(pending, category))
        data(submit(pending, attempt["id"], [(a + 1) % 4 for a in right_answers(attempt)]))
        assert start(pending, category).status_code == 201

    def test_time_limit_and_answer_count(self, pending, category):
        add_questions(category, 3)
        attempt = data(start(pending, category))
        assert attempt["total"] == 3, "fewer questions when the service has fewer"
        assert submit(pending, attempt["id"], [0]).json()["error"]["code"] == "answer_all"
        SkillTestAttempt.objects.update(expires_at=timezone.now() - timedelta(seconds=1))
        resp = submit(pending, attempt["id"], right_answers(attempt))
        assert resp.status_code == 409 and resp.json()["error"]["code"] == "test_expired"
        assert SkillTestAttempt.objects.get().passed is False

    def test_only_own_services_and_own_attempts(self, pending, make_worker, category):
        other = ServiceCategory.objects.get_or_create(slug="plumber", defaults={"name": "Plumber"})[0]
        add_questions(other)
        assert start(pending, other).json()["error"]["code"] == "no_skill_test"
        add_questions(category)
        attempt = data(start(pending, category))
        stranger = make_worker(verified=False)
        assert submit(stranger, attempt["id"], [0] * 5).status_code == 404

    def test_switched_off_needs_no_test(self, pending, category, admin_user):
        add_questions(category)
        PlatformSettings.objects.filter(pk=PlatformSettings.load().pk).update(skill_test_enabled=False)
        assert data(client_for(pending.user).get(URL))["tests"] == []
        assert start(pending, category).json()["error"]["code"] == "skill_tests_off"
        assert client_for(admin_user).post(f"{ADMIN}workers/{pending.pk}/verify/").status_code == 200

    def test_questions_in_urdu(self, pending, category):
        add_questions(category)
        resp = client_for(pending.user).post(f"{URL}start/", {"category": category.pk}, format="json",
                                             HTTP_ACCEPT_LANGUAGE="ur")
        q = data(resp)["questions"][0]
        assert q["text"].startswith("سوال") and q["choices"] == ["الف", "ب", "ج", "د"]

    def test_customers_cannot_take_tests(self, customer):
        assert client_for(customer).get(URL).status_code == 403


@pytest.mark.django_db
class TestAdmin:
    def test_write_and_change_questions(self, admin_user, category, worker):
        c = client_for(admin_user)
        q = data(c.post(f"{ADMIN}skill-questions/", {
            "category": category.pk, "text": " Which wire is earth? ", "choices": ["Red", " Green "],
            "choices_ur": [], "correct_choice": 1}, format="json"))
        assert q["text"] == "Which wire is earth?" and q["choices"] == ["Red", "Green"] and q["is_active"]
        bad = [
            {"choices": ["Only one"]},
            {"choices": ["A", "B"], "correct_choice": 2},
            {"choices": ["A", "B"], "choices_ur": ["الف"]},
            {"choices": ["A", ""]},
        ]
        for extra in bad:
            body = {"category": category.pk, "text": "Q?", "correct_choice": 0, **extra}
            assert c.post(f"{ADMIN}skill-questions/", body, format="json").status_code == 400, extra
        changed = data(c.patch(f"{ADMIN}skill-questions/{q['id']}/", {"is_active": False}, format="json"))
        assert changed["is_active"] is False
        assert len(data(c.get(f"{ADMIN}skill-questions/", {"category": category.pk}))) == 1
        assert AuditLog.objects.filter(action=AuditLog.Action.SKILL_QUESTION_CHANGED).count() == 2
        assert c.delete(f"{ADMIN}skill-questions/{q['id']}/").status_code == 405
        assert client_for(worker.user).get(f"{ADMIN}skill-questions/").status_code == 403

    def test_inactive_questions_are_not_asked(self, pending, category):
        qs = add_questions(category)
        SkillQuestion.objects.filter(pk__in=[q.pk for q in qs[:3]]).update(is_active=False)
        assert data(start(pending, category))["total"] == 2

    def test_results_list_and_settings(self, admin_user, pending, category):
        add_questions(category)
        attempt = data(start(pending, category))
        data(submit(pending, attempt["id"], right_answers(attempt)))
        c = client_for(admin_user)
        rows = data(c.get(f"{ADMIN}skill-tests/", {"worker": pending.pk}))["results"]
        assert rows[0]["passed"] is True and rows[0]["percent"] == 100
        s = data(c.patch(f"{ADMIN}settings/", {"skill_test_pass_percent": 80, "skill_test_questions": 10},
                         format="json"))
        assert s["skill_test_pass_percent"] == 80 and s["skill_test_questions"] == 10
        assert c.patch(f"{ADMIN}settings/", {"skill_test_pass_percent": 10}, format="json").status_code == 400

    def test_seed_command(self, db):
        from django.core.management import call_command

        call_command("seed_skill_questions")
        n = SkillQuestion.objects.count()
        assert n >= 10
        call_command("seed_skill_questions")
        assert SkillQuestion.objects.count() == n
