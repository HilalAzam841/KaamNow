from django.urls import path

from . import views

urlpatterns = [
    path("", views.MyMembershipView.as_view(), name="membership"),
    path("plans/", views.PlanListView.as_view(), name="membership-plans"),
]
