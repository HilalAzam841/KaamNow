from django.core.exceptions import ValidationError as DjangoValidationError
from rest_framework import serializers

from apps.common.validators import normalize_pk_phone

from . import services
from .models import BusinessAccount, BusinessAddress, BusinessInvoice, BusinessMember


class MemberSerializer(serializers.ModelSerializer):
    full_name = serializers.CharField(source="user.full_name", read_only=True)
    phone = serializers.CharField(source="user.phone", read_only=True)

    class Meta:
        model = BusinessMember
        fields = ["id", "full_name", "phone", "role", "created_at"]


class AddMemberSerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=20)
    role = serializers.ChoiceField(choices=[BusinessMember.Role.MANAGER, BusinessMember.Role.STAFF],
                                   default=BusinessMember.Role.STAFF)

    def validate_phone(self, value):
        try:
            return normalize_pk_phone(value)
        except DjangoValidationError as exc:
            raise serializers.ValidationError(exc.messages) from None


class AddressSerializer(serializers.ModelSerializer):
    latitude = serializers.DecimalField(max_digits=9, decimal_places=6, min_value=-90, max_value=90)
    longitude = serializers.DecimalField(max_digits=9, decimal_places=6, min_value=-180, max_value=180)

    class Meta:
        model = BusinessAddress
        fields = ["id", "name", "address", "area", "latitude", "longitude"]


class InvoiceSerializer(serializers.ModelSerializer):
    business_name = serializers.CharField(source="business.name", read_only=True)

    class Meta:
        model = BusinessInvoice
        fields = ["id", "number", "business", "business_name", "period_end", "amount", "jobs_count", "due_date",
                  "status", "paid_at", "paid_reference", "created_at"]
        read_only_fields = fields


class InvoiceLineSerializer(serializers.Serializer):
    booking_id = serializers.IntegerField(source="booking.id")
    date = serializers.DateTimeField(source="confirmed_at")
    service = serializers.CharField(source="booking.request.category.display_name")
    title = serializers.CharField(source="booking.request.title")
    booked_by = serializers.CharField(source="payer.full_name")
    worker = serializers.CharField(source="booking.worker.user.full_name")
    amount = serializers.DecimalField(max_digits=12, decimal_places=2)


class InvoiceDetailSerializer(InvoiceSerializer):
    lines = serializers.SerializerMethodField()
    ntn = serializers.CharField(source="business.ntn", read_only=True)
    billing_address = serializers.CharField(source="business.billing_address", read_only=True)

    class Meta(InvoiceSerializer.Meta):
        fields = InvoiceSerializer.Meta.fields + ["ntn", "billing_address", "lines"]
        read_only_fields = fields

    def get_lines(self, obj) -> list[dict]:
        payments = obj.payments.select_related(
            "booking__request__category", "booking__worker__user", "payer").order_by("confirmed_at")
        return InvoiceLineSerializer(payments, many=True).data


class BusinessSerializer(serializers.ModelSerializer):
    """The business as its members see it."""

    my_role = serializers.SerializerMethodField()
    members = serializers.SerializerMethodField()
    addresses = AddressSerializer(many=True, read_only=True)
    balance = serializers.SerializerMethodField()

    class Meta:
        model = BusinessAccount
        fields = ["id", "name", "contact_phone", "email", "billing_address", "ntn", "status", "monthly_billing",
                  "credit_limit", "admin_note", "my_role", "members", "addresses", "balance", "created_at"]
        read_only_fields = ["id", "status", "monthly_billing", "credit_limit", "admin_note", "my_role", "members",
                            "addresses", "balance", "created_at"]

    def _member(self):
        return self.context.get("member")

    def get_my_role(self, obj) -> str | None:
        m = self._member()
        return m.role if m else None

    def get_members(self, obj) -> list[dict]:
        m = self._member()
        if m is None or not m.can_manage:
            return []
        return MemberSerializer(obj.members.select_related("user"), many=True).data

    def get_balance(self, obj) -> dict | None:
        m = self._member()
        if m is None or not m.can_manage:
            return None
        return {k: f"{v:.2f}" for k, v in services.balance(obj).items()}

    def validate_name(self, value):
        value = value.strip()
        if len(value) < 2:
            raise serializers.ValidationError("Enter the business name.")
        return value


class AdminBusinessSerializer(serializers.ModelSerializer):
    owner_name = serializers.CharField(source="owner.record_name", read_only=True)
    owner_phone = serializers.CharField(source="owner.record_phone", read_only=True)
    members_count = serializers.IntegerField(source="members.count", read_only=True)
    balance = serializers.SerializerMethodField()

    class Meta:
        model = BusinessAccount
        fields = ["id", "name", "owner", "owner_name", "owner_phone", "contact_phone", "email", "billing_address",
                  "ntn", "status", "monthly_billing", "credit_limit", "admin_note", "members_count", "balance",
                  "created_at"]
        read_only_fields = ["id", "name", "owner", "owner_name", "owner_phone", "contact_phone", "email",
                            "billing_address", "ntn", "members_count", "balance", "created_at"]

    def get_balance(self, obj) -> dict:
        return {k: f"{v:.2f}" for k, v in services.balance(obj).items()}


class MarkPaidSerializer(serializers.Serializer):
    reference = serializers.CharField(max_length=100)


class MakeInvoiceSerializer(serializers.Serializer):
    period_end = serializers.DateField(required=False, help_text="Default: today.")
