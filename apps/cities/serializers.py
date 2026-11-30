from django.utils.translation import gettext as _
from rest_framework import serializers

from apps.catalog.models import ServiceCategory

from .models import City


class CitySerializer(serializers.ModelSerializer):
    """Public view of a city. `category_ids` is null when every service is offered there."""

    category_ids = serializers.SerializerMethodField()
    emergency_fee = serializers.SerializerMethodField()

    class Meta:
        model = City
        fields = ["id", "name", "slug", "latitude", "longitude", "radius_km", "category_ids", "emergency_fee"]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        data["name"] = instance.display_name
        return data

    def get_category_ids(self, obj) -> list[int] | None:
        ids = [c.pk for c in obj.categories.all()]
        return ids or None

    def get_emergency_fee(self, obj) -> str | None:
        return f"{obj.emergency_fee:.2f}" if obj.emergency_fee is not None else None


class AdminCitySerializer(serializers.ModelSerializer):
    categories = serializers.PrimaryKeyRelatedField(
        queryset=ServiceCategory.objects.all(), many=True, required=False,
        help_text="Services offered here. Empty: every active service.",
    )
    open_requests = serializers.SerializerMethodField()
    total_requests = serializers.SerializerMethodField()

    class Meta:
        model = City
        fields = ["id", "name", "name_ur", "slug", "latitude", "longitude", "radius_km", "is_active", "categories",
                  "emergency_fee", "sort_order", "open_requests", "total_requests", "created_at", "updated_at"]
        read_only_fields = ["id", "created_at", "updated_at"]
        extra_kwargs = {"slug": {"required": False}}

    def get_open_requests(self, obj) -> int:
        return getattr(obj, "open_requests", 0)

    def get_total_requests(self, obj) -> int:
        return getattr(obj, "total_requests", 0)

    def validate_name(self, value):
        value = value.strip()
        qs = City.objects.filter(name__iexact=value)
        if self.instance:
            qs = qs.exclude(pk=self.instance.pk)
        if qs.exists():
            raise serializers.ValidationError(_("A city with this name already exists."))
        return value


class LocateSerializer(serializers.Serializer):
    latitude = serializers.DecimalField(max_digits=9, decimal_places=6, min_value=-90, max_value=90)
    longitude = serializers.DecimalField(max_digits=9, decimal_places=6, min_value=-180, max_value=180)
