"""Skills tests: before an admin approves a new worker, they pass a short quiz for each of their services.

A service only needs a test when admins have written questions for it, so nothing changes until they do.
"""
import random
from datetime import timedelta

from django.db import transaction
from django.utils import timezone
from django.utils.translation import gettext as _
from rest_framework import status as http_status

from apps.common.exceptions import BusinessRuleError

from .models import SkillQuestion, SkillTestAttempt

TIME_LIMIT = timedelta(minutes=15)


def _settings():
    from apps.billing.models import PlatformSettings

    return PlatformSettings.load()


def required_categories(worker, platform=None):
    """The worker's services that have a skills test (at least one active question)."""
    platform = platform or _settings()
    if not platform.skill_test_enabled:
        return []
    from apps.catalog.models import ServiceCategory

    return list(
        ServiceCategory.objects.filter(
            worker_services__worker=worker, worker_services__is_active=True,
            skill_questions__is_active=True,
        ).distinct().order_by("sort_order", "name")
    )


def _attempts(worker, category):
    return SkillTestAttempt.objects.filter(worker=worker, category=category)


def has_passed(worker, category):
    return _attempts(worker, category).filter(passed=True).exists()


def missing(worker, platform=None):
    """Services the worker still has to pass a test for."""
    return [c for c in required_categories(worker, platform) if not has_passed(worker, c)]


def _retry_at(last, platform):
    if last is None or last.passed is not False or not platform.skill_test_retry_hours:
        return None
    at = (last.submitted_at or last.expires_at) + timedelta(hours=platform.skill_test_retry_hours)
    return at if at > timezone.now() else None


def _open(attempt):
    return attempt is not None and attempt.submitted_at is None and attempt.expires_at > timezone.now()


def status(worker, platform=None):
    """One row per service that has a test: passed, failed (with when to retry), in progress or not taken."""
    platform = platform or _settings()
    rows = []
    for category in required_categories(worker, platform):
        attempts = list(_attempts(worker, category)[:20])
        passed = next((a for a in attempts if a.passed), None)
        last = attempts[0] if attempts else None
        _close_if_expired(last)
        if passed:
            state, shown = "passed", passed
        elif _open(last):
            state, shown = "in_progress", last
        elif last is not None:
            state, shown = "failed", last
        else:
            state, shown = "not_taken", None
        rows.append({
            "category": category.pk,
            "category_name": category.display_name,
            "status": state,
            "attempt_id": shown.pk if shown else None,
            "correct": shown.correct if shown and shown.submitted_at else None,
            "total": shown.total if shown else None,
            "percent": shown.percent if shown and shown.submitted_at else None,
            "attempts": len(attempts),
            "retry_at": _retry_at(last, platform) if state == "failed" else None,
        })
    return rows


def _close_if_expired(attempt):
    """A test left open past its time counts as failed, with the answers it has (none)."""
    if attempt is not None and attempt.submitted_at is None and attempt.expires_at <= timezone.now():
        attempt.passed = False
        attempt.submitted_at = attempt.expires_at
        attempt.save(update_fields=["passed", "submitted_at", "updated_at"])


@transaction.atomic
def start(worker, category):
    from apps.accounts.models import WorkerProfile

    platform = _settings()
    WorkerProfile.objects.select_for_update().get(pk=worker.pk)  # one start at a time per worker
    if not platform.skill_test_enabled:
        raise BusinessRuleError(_("Skills tests are switched off."), code="skill_tests_off")
    if category not in required_categories(worker, platform):
        raise BusinessRuleError(_("There is no skills test for this service on your profile."),
                                code="no_skill_test")
    if has_passed(worker, category):
        raise BusinessRuleError(_("You have already passed this test."), code="already_passed",
                                status_code=http_status.HTTP_409_CONFLICT)
    last = _attempts(worker, category).first()
    _close_if_expired(last)
    if _open(last):
        return last
    retry_at = _retry_at(last, platform)
    if retry_at:
        raise BusinessRuleError(
            _("You can try this test again from %(time)s.") % {"time": timezone.localtime(retry_at).strftime("%d %b, %I:%M %p")},
            code="retry_later", status_code=http_status.HTTP_409_CONFLICT,
        )
    ids = list(SkillQuestion.objects.filter(category=category, is_active=True).values_list("pk", flat=True))
    picked = random.sample(ids, min(len(ids), platform.skill_test_questions))
    return SkillTestAttempt.objects.create(
        worker=worker, category=category, question_ids=picked, total=len(picked),
        expires_at=timezone.now() + TIME_LIMIT,
    )


def questions(attempt):
    """The attempt's questions in its order (answers not included)."""
    by_id = SkillQuestion.objects.in_bulk(attempt.question_ids)
    return [by_id[i] for i in attempt.question_ids if i in by_id]


def submit(worker, attempt, answers):
    if attempt.worker_id == worker.pk and attempt.submitted_at is None and attempt.expires_at <= timezone.now():
        _close_if_expired(attempt)  # saved before refusing, so it counts as a failed go
        raise BusinessRuleError(_("Time is up for this test. Start it again when you can."), code="test_expired",
                                status_code=http_status.HTTP_409_CONFLICT)
    return _grade(worker, attempt, answers)


@transaction.atomic
def _grade(worker, attempt, answers):
    attempt = SkillTestAttempt.objects.select_for_update().get(pk=attempt.pk)
    if attempt.worker_id != worker.pk:
        raise BusinessRuleError(_("This is not your test."), status_code=http_status.HTTP_404_NOT_FOUND)
    if attempt.submitted_at is not None:
        raise BusinessRuleError(_("This test has already been handed in."), code="already_submitted",
                                status_code=http_status.HTTP_409_CONFLICT)
    if attempt.expires_at <= timezone.now():
        raise BusinessRuleError(_("Time is up for this test. Start it again when you can."), code="test_expired",
                                status_code=http_status.HTTP_409_CONFLICT)
    if len(answers) != len(attempt.question_ids):
        raise BusinessRuleError(_("Answer every question."), code="answer_all")
    by_id = SkillQuestion.objects.in_bulk(attempt.question_ids)
    correct = sum(1 for qid, a in zip(attempt.question_ids, answers, strict=True)
                  if qid in by_id and by_id[qid].correct_choice == a)
    platform = _settings()
    attempt.answers = list(answers)
    attempt.correct = correct
    attempt.passed = correct * 100 >= platform.skill_test_pass_percent * attempt.total
    attempt.submitted_at = timezone.now()
    attempt.save(update_fields=["answers", "correct", "passed", "submitted_at", "updated_at"])
    if attempt.passed and not worker.is_verified and not missing(worker, platform):
        _tell_admins_if_ready(worker)
    return attempt


def _tell_admins_if_ready(worker):
    """All tests passed: if the CNIC is in too, the registration is ready for an admin."""
    from apps.accounts.models import WorkerDocument
    from apps.accounts.services import notify_admins_new_worker

    types = set(worker.documents.values_list("document_type", flat=True))
    if {WorkerDocument.DocumentType.CNIC_FRONT, WorkerDocument.DocumentType.CNIC_BACK} <= types:
        notify_admins_new_worker(worker)


def check_can_verify(worker):
    left = missing(worker)
    if left:
        raise BusinessRuleError(
            _("This worker has not passed the skills test for: %(services)s.")
            % {"services": ", ".join(c.display_name for c in left)},
            code="skill_test_pending", status_code=http_status.HTTP_409_CONFLICT,
        )
