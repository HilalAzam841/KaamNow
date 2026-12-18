from django.urls import path

from apps.notifications.consumers import UserConsumer

from .consumers import BookingConsumer

websocket_urlpatterns = [
    path("ws/bookings/<int:booking_id>/", BookingConsumer.as_asgi()),
    path("ws/me/", UserConsumer.as_asgi()),
]
