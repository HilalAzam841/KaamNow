from django.contrib import admin

from .models import SupportConversation, SupportMessage


class SupportMessageInline(admin.TabularInline):
    model = SupportMessage
    extra = 0
    fields = ["created_at", "from_staff", "sender", "body"]
    readonly_fields = fields


@admin.register(SupportConversation)
class SupportConversationAdmin(admin.ModelAdmin):
    list_display = ["id", "user", "status", "last_message_at", "admin_unread"]
    list_filter = ["status"]
    search_fields = ["user__phone", "user__full_name"]
    raw_id_fields = ["user", "closed_by"]
    inlines = [SupportMessageInline]
