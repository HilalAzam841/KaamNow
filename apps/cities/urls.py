from django.urls import path

from .views import CitiesView, LocateCityView

urlpatterns = [
    path("", CitiesView.as_view(), name="cities"),
    path("locate/", LocateCityView.as_view(), name="city-locate"),
]
