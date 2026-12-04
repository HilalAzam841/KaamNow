from django.urls import path

from . import views

urlpatterns = [
    path("", views.MySupportChatView.as_view(), name="support-chat"),
    path("messages/", views.MySupportMessagesView.as_view(), name="support-chat-messages"),
    path("read/", views.MySupportReadView.as_view(), name="support-chat-read"),
]
