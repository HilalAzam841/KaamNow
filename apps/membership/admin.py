from django.contrib import admin

from .models import CustomerMembership, MembershipPlan


@admin.register(MembershipPlan)
class MembershipPlanAdmin(admin.ModelAdmin):
    list_display = ["name", "price", "duration_days", "discount_percent", "covers_emergency_fee", "priority",
                    "is_active"]


@admin.register(CustomerMembership)
class CustomerMembershipAdmin(admin.ModelAdmin):
    list_display = ["customer", "plan", "status", "starts_at", "ends_at"]
    list_filter = ["status", "plan"]
    raw_id_fields = ["customer", "payment", "activated_by"]
