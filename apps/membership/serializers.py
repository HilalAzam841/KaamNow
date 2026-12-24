from rest_framework import serializers

from apps.billing.serializers import ONLINE_METHOD_CHOICES, CheckoutSerializer

from .models import CustomerMembership, MembershipPlan


class MembershipPlanSerializer(serializers.ModelSerializer):
    """A plan as customers see it, in their language."""

    name = serializers.CharField(source="display_name", read_only=True)
    description = serializers.CharField(source="display_description", read_only=True)

    class Meta:
        model = MembershipPlan
        fields = ["id", "name", "description", "price", "duration_days", "discount_percent", "max_discount_per_job",
                  "covers_emergency_fee", "priority"]
        read_only_fields = fields


class MembershipSerializer(serializers.ModelSerializer):
    plan = MembershipPlanSerializer(read_only=True)

    class Meta:
        model = CustomerMembership
        fields = ["id", "plan", "status", "amount", "starts_at", "ends_at", "created_at"]
        read_only_fields = fields


class MyMembershipSerializer(serializers.Serializer):
    active = MembershipSerializer(allow_null=True, help_text="The membership in force now, or null.")
    saved = serializers.DecimalField(max_digits=12, decimal_places=2,
                                     help_text="What the membership has saved on paid jobs while it has been active.")
    history = MembershipSerializer(many=True)


class BuyMembershipSerializer(serializers.Serializer):
    plan = serializers.PrimaryKeyRelatedField(queryset=MembershipPlan.objects.all())
    method = serializers.ChoiceField(choices=ONLINE_METHOD_CHOICES)


class BuyMembershipResponseSerializer(serializers.Serializer):
    membership = MembershipSerializer()
    checkout = CheckoutSerializer(allow_null=True)


class AdminMembershipPlanSerializer(serializers.ModelSerializer):
    members = serializers.SerializerMethodField(help_text="Customers with this plan active now.")

    class Meta:
        model = MembershipPlan
        fields = ["id", "name", "name_ur", "description", "description_ur", "price", "duration_days",
                  "discount_percent", "max_discount_per_job", "covers_emergency_fee", "priority", "is_active",
                  "sort_order", "members", "created_at"]
        read_only_fields = ["id", "members", "created_at"]

    def get_members(self, obj) -> int:
        return obj.memberships.filter(status=CustomerMembership.Status.ACTIVE).count()


class AdminMembershipSerializer(serializers.ModelSerializer):
    plan_name = serializers.CharField(source="plan.name", read_only=True)
    customer_name = serializers.CharField(source="customer.record_name", read_only=True)
    customer_phone = serializers.CharField(source="customer.record_phone", read_only=True)
    payment_reference = serializers.CharField(source="payment.reference", read_only=True, default="")

    class Meta:
        model = CustomerMembership
        fields = ["id", "customer", "customer_name", "customer_phone", "plan", "plan_name", "status", "amount",
                  "starts_at", "ends_at", "payment", "payment_reference", "activated_by", "created_at"]
        read_only_fields = fields
