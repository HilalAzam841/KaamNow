from django.apps import AppConfig


class CitiesConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "apps.cities"
    label = "cities"

    def ready(self):
        from . import signals  # noqa: F401  (keeps users' city and area up to date)
