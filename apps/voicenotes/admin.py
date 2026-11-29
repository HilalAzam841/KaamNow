from django.contrib import admin

from .models import RequestVoiceNote


@admin.register(RequestVoiceNote)
class RequestVoiceNoteAdmin(admin.ModelAdmin):
    list_display = ["request", "seconds", "content_type", "size", "created_at"]
    exclude = ["audio"]  # private: play it from the admin app, where it is audited
    readonly_fields = ["request", "seconds", "content_type", "size"]
