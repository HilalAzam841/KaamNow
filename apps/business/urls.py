from django.urls import path

from . import views

urlpatterns = [
    path("", views.MyBusinessView.as_view(), name="business"),
    path("members/", views.MembersView.as_view(), name="business-members"),
    path("members/<int:pk>/", views.MemberView.as_view(), name="business-member"),
    path("leave/", views.LeaveView.as_view(), name="business-leave"),
    path("addresses/", views.AddressesView.as_view(), name="business-addresses"),
    path("addresses/<int:pk>/", views.AddressView.as_view(), name="business-address"),
    path("jobs/", views.BusinessJobsView.as_view(), name="business-jobs"),
    path("invoices/", views.InvoicesView.as_view(), name="business-invoices"),
    path("invoices/<int:pk>/", views.InvoiceView.as_view(), name="business-invoice"),
]
