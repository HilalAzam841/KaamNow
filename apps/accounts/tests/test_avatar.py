"""The app's header shows the signed-in user's photo."""

import pytest

from conftest import client_for, data, make_image

pytestmark = pytest.mark.django_db


def test_customer_uploads_avatar(customer):
    c = client_for(customer)
    assert data(c.get("/api/v1/auth/me/"))["avatar"] is None
    resp = c.patch("/api/v1/auth/me/", {"avatar": make_image()}, format="multipart")
    assert resp.status_code == 200
    avatar = data(resp)["avatar"]
    assert avatar.startswith("http") and "/avatars/" in avatar


def test_worker_falls_back_to_profile_picture(worker):
    c = client_for(worker.user)
    assert data(c.get("/api/v1/auth/me/"))["avatar"] is None
    c.patch("/api/v1/workers/me/", {"profile_picture": make_image()}, format="multipart")
    worker.refresh_from_db()
    assert worker.profile_picture
    assert data(c.get("/api/v1/auth/me/"))["avatar"].endswith(worker.profile_picture.url)
