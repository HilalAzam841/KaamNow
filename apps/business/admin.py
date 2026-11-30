from django.contrib import admin

from .models import BusinessAccount, BusinessAddress, BusinessInvoice, BusinessMember


class MemberInline(admin.TabularInline):
    model = BusinessMember
    raw_id_fields = ["user", "added_by"]
    extra = 0


@admin.register(BusinessAccount)
class BusinessAccountAdmin(admin.ModelAdmin):
    list_display = ["name", "owner", "status", "monthly_billing", "credit_limit", "created_at"]
    list_filter = ["status", "monthly_billing"]
    raw_id_fields = ["owner"]
    inlines = [MemberInline]


admin.site.register(BusinessAddress)


@admin.register(BusinessInvoice)
class BusinessInvoiceAdmin(admin.ModelAdmin):
    list_display = ["number", "business", "amount", "status", "due_date"]
    list_filter = ["status"]
    filter_horizontal = ["payments"]
