from django.apps import AppConfig


class VoiceNotesConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "apps.voicenotes"
    label = "voicenotes"
    verbose_name = "Voice notes on jobs"
