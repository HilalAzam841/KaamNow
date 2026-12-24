from django.utils.translation import gettext as _
from rest_framework import serializers

from apps.accounts.models import User

from .models import AuditLog


class RejectWorkerSerializer(serializers.Serializer):
    reason = serializers.CharField(max_length=500)


class SuspendUserSerializer(serializers.Serializer):
    reason = serializers.CharField(max_length=255)


class AdminUserSerializer(serializers.ModelSerializer):
    full_name = serializers.CharField(source="record_name", read_only=True)
    phone = serializers.CharField(source="record_phone", read_only=True)
    city_name = serializers.SerializerMethodField()
    services = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = ["id", "phone", "email", "full_name", "role", "is_active", "is_suspended", "suspended_reason",
                  "date_joined", "deleted_at", "last_login", "city", "city_name", "area", "services"]
        read_only_fields = fields

    def get_city_name(self, obj) -> str | None:
        return obj.city.display_name if obj.city_id else None

    def get_services(self, obj) -> list[str]:
        """Names of the services a worker offers (empty for customers and admins)."""
        if obj.role != User.Role.WORKER:
            return []
        profile = getattr(obj, "worker_profile", None)
        if profile is None:
            return []
        return [s.category.display_name for s in profile.services.all() if s.is_active]


class AuditLogSerializer(serializers.ModelSerializer):
    actor_name = serializers.CharField(source="actor.record_name", default=None, read_only=True)

    class Meta:
        model = AuditLog
        fields = ["id", "actor", "actor_name", "action", "target_type", "target_id", "metadata", "ip_address",
                  "created_at"]
        read_only_fields = fields


class DateRangeSerializer(serializers.Serializer):
    date_from = serializers.DateField(required=False)
    date_to = serializers.DateField(required=False)

    def validate(self, attrs):
        if attrs.get("date_from") and attrs.get("date_to") and attrs["date_from"] > attrs["date_to"]:
            raise serializers.ValidationError(_("date_from must be before date_to."))
        return attrs
