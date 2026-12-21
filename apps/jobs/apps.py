from django.apps import AppConfig


class JobsConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "apps.jobs"
    label = "jobs"

    def ready(self):
        from . import live_updates  # noqa: F401  (tells open apps to reload when jobs and offers change)
