from django.contrib import admin

from .models import SkillQuestion, SkillTestAttempt


@admin.register(SkillQuestion)
class SkillQuestionAdmin(admin.ModelAdmin):
    list_display = ["id", "category", "text", "is_active"]
    list_filter = ["category", "is_active"]


@admin.register(SkillTestAttempt)
class SkillTestAttemptAdmin(admin.ModelAdmin):
    list_display = ["id", "worker", "category", "correct", "total", "passed", "created_at"]
    list_filter = ["passed", "category"]
    raw_id_fields = ["worker"]
