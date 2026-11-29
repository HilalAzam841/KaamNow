"""New workers wait for an admin. Admins are told when a registration is complete; the worker is
told by app notification and SMS when it is approved or rejected."""

import logging

import pytest

from apps.notifications.models import Notification
from conftest import add_cnic_documents, client_for, make_image

pytestmark = pytest.mark.django_db
DOCS = "/api/v1/workers/documents/"
A = "/api/v1/admin/"


def upload(worker, kind):
    return client_for(worker.user).post(DOCS, {"document_type": kind, "file": make_image()}, format="multipart")


def sms_lines(caplog):
    return [r.getMessage() for r in caplog.records if r.getMessage().startswith("SMS to")]


class TestAdminsAreTold:
    def test_once_both_cnic_sides_are_in(self, make_worker, admin_user):
        w = make_worker(verified=False, available=False)
        assert upload(w, "cnic_front").status_code == 201
        assert not Notification.objects.filter(user=admin_user).exists()
        assert upload(w, "cnic_back").status_code == 201
        n = Notification.objects.get(user=admin_user)
        assert n.title == "New worker waiting for approval" and n.data == {"worker_id": w.pk}
        assert w.user.full_name in n.body
        upload(w, "cnic_front")  # a better photo later does not notify again
        assert Notification.objects.filter(user=admin_user).count() == 1

    def test_again_after_a_rejection(self, make_worker, admin_user):
        w = make_worker(verified=False, available=False)
        add_cnic_documents(w)
        client_for(admin_user).post(f"{A}workers/{w.pk}/reject/", {"reason": "CNIC photo unreadable"})
        Notification.objects.filter(user=admin_user).delete()
        w.refresh_from_db()
        w.user.worker_profile = w  # the logged-in user sees the rejection
        upload(w, "cnic_front")
        w.refresh_from_db()
        assert w.verification_status == "pending"
        assert Notification.objects.filter(user=admin_user, title="New worker waiting for approval").count() == 1


class TestWorkerIsTold:
    def test_approval_by_app_and_sms(self, make_worker, admin_user, caplog, settings,
                                     django_capture_on_commit_callbacks):
        settings.SMS_BACKEND = "console"
        settings.DEBUG = True
        caplog.set_level(logging.WARNING, logger="apps.common.sms")
        w = make_worker(verified=False, available=False)
        add_cnic_documents(w)
        with django_capture_on_commit_callbacks(execute=True):
            assert client_for(admin_user).post(f"{A}workers/{w.pk}/verify/").status_code == 200
        n = Notification.objects.get(user=w.user)
        assert n.title == "You are registered successfully"
        [line] = sms_lines(caplog)
        assert w.user.phone in line and "registered successfully" in line

    def test_rejection_by_app_and_sms_with_the_reason(self, make_worker, admin_user, caplog, settings,
                                                      django_capture_on_commit_callbacks):
        settings.SMS_BACKEND = "console"
        settings.DEBUG = True
        caplog.set_level(logging.WARNING, logger="apps.common.sms")
        w = make_worker(verified=False, available=False)
        with django_capture_on_commit_callbacks(execute=True):
            client_for(admin_user).post(f"{A}workers/{w.pk}/reject/", {"reason": "CNIC photo unreadable"})
        [line] = sms_lines(caplog)
        assert "CNIC photo unreadable" in line

    def test_sms_in_urdu_for_urdu_workers(self, make_worker, admin_user, caplog, settings,
                                          django_capture_on_commit_callbacks):
        settings.SMS_BACKEND = "console"
        settings.DEBUG = True
        caplog.set_level(logging.WARNING, logger="apps.common.sms")
        w = make_worker(verified=False, available=False)
        w.user.language = "ur"
        w.user.save(update_fields=["language"])
        add_cnic_documents(w)
        with django_capture_on_commit_callbacks(execute=True):
            client_for(admin_user).post(f"{A}workers/{w.pk}/verify/")
        [line] = sms_lines(caplog)
        assert "کام ناؤ" in line

    def test_no_sms_service_still_approves(self, make_worker, admin_user, settings,
                                           django_capture_on_commit_callbacks):
        settings.SMS_BACKEND = "console"
        settings.DEBUG = False  # console only works while developing
        w = make_worker(verified=False, available=False)
        add_cnic_documents(w)
        with django_capture_on_commit_callbacks(execute=True):
            assert client_for(admin_user).post(f"{A}workers/{w.pk}/verify/").status_code == 200
        w.refresh_from_db()
        assert w.verification_status == "verified"
