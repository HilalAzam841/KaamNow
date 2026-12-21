from django.core.management.base import BaseCommand

from apps.cities.user_location import refresh_all


class Command(BaseCommand):
    help = "Work out every user's city and area again from their location."

    def handle(self, *args, **options):
        changed = refresh_all()
        self.stdout.write(self.style.SUCCESS(f"Updated {changed} users."))
