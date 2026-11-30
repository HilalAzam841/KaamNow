from django.contrib import admin

from .models import City


@admin.register(City)
class CityAdmin(admin.ModelAdmin):
    list_display = ["name", "latitude", "longitude", "radius_km", "is_active", "emergency_fee", "sort_order"]
    list_filter = ["is_active"]
    filter_horizontal = ["categories"]
    prepopulated_fields = {"slug": ["name"]}
