"""Photos anyone else can see must not carry the GPS position phones write into them."""

import io

import pytest
from django.core.files.uploadedfile import SimpleUploadedFile
from PIL import Image

from apps.jobs.models import ServiceRequestImage
from conftest import client_for, make_image, request_payload

pytestmark = pytest.mark.django_db
GPS_IFD = 0x8825


def phone_photo():
    exif = Image.Exif()
    exif[0x010F] = "PhoneMaker"
    exif[GPS_IFD] = {1: "N", 2: (31.0, 31.0, 12.0), 3: "E", 4: (74.0, 21.0, 0.0)}
    buf = io.BytesIO()
    Image.new("RGB", (40, 20), (200, 30, 30)).save(buf, "JPEG", exif=exif)
    with Image.open(io.BytesIO(buf.getvalue())) as img:
        assert img.getexif().get_ifd(GPS_IFD)  # the upload really has a position
    return SimpleUploadedFile("home.jpg", buf.getvalue(), content_type="image/jpeg")


def assert_clean(field_file):
    with Image.open(field_file.path) as img:
        assert not dict(img.getexif()) and not img.getexif().get_ifd(GPS_IFD)


def test_job_photo_has_no_location(customer, category):
    payload = {**request_payload(category), "images": [phone_photo()]}
    assert client_for(customer).post("/api/v1/requests/", payload, format="multipart").status_code == 201
    assert_clean(ServiceRequestImage.objects.get().image)


def test_avatar_has_no_location(customer):
    resp = client_for(customer).patch("/api/v1/auth/me/", {"avatar": phone_photo()}, format="multipart")
    assert resp.status_code == 200
    customer.refresh_from_db()
    assert_clean(customer.avatar)


def test_worker_picture_has_no_location(worker):
    resp = client_for(worker.user).patch("/api/v1/workers/me/", {"profile_picture": phone_photo()}, format="multipart")
    assert resp.status_code == 200
    worker.refresh_from_db()
    assert_clean(worker.profile_picture)


def test_cut_off_photo_is_refused(customer, category):
    whole = make_image(size=(400, 400)).read()
    payload = {**request_payload(category),
               "images": [SimpleUploadedFile("cut.jpg", whole[: len(whole) // 2], content_type="image/jpeg")]}
    assert client_for(customer).post("/api/v1/requests/", payload, format="multipart").status_code == 400
    assert not ServiceRequestImage.objects.exists()
