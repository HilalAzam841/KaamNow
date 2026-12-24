from django.db import migrations


def remove_fee(apps, schema_editor):
    """Emergency jobs cost nothing extra. Bookings already made keep the fee the customer agreed to."""
    apps.get_model("billing", "PlatformSettings").objects.update(emergency_fee=0)
    apps.get_model("cities", "City").objects.update(emergency_fee=None)
    apps.get_model("jobs", "ServiceRequest").objects.filter(status="open", emergency_fee__gt=0).update(emergency_fee=0)
    apps.get_model("membership", "MembershipPlan").objects.update(covers_emergency_fee=False)


class Migration(migrations.Migration):
    dependencies = [
        ("billing", "0019_commission_without_payment"),
        ("cities", "0003_place_existing_users"),
        ("jobs", "0011_servicerequest_is_priority"),
        ("membership", "0002_starter_plan"),
    ]
    operations = [migrations.RunPython(remove_fee, migrations.RunPython.noop)]
