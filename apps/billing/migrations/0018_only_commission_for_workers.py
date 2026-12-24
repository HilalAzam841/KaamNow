from django.db import migrations


def switch_off_paid_plans(apps, schema_editor):
    """Workers pay only the commission for now: no monthly plans and no paid featured spots.

    An admin can switch any of them on again under Plans. Plans already bought run until they end.
    """
    apps.get_model("billing", "SubscriptionPlan").objects.filter(price__gt=0, is_default=False).update(is_active=False)
    apps.get_model("billing", "FeaturedPlan").objects.update(is_active=False)


class Migration(migrations.Migration):
    dependencies = [("billing", "0017_offer_expiry_minutes")]
    operations = [migrations.RunPython(switch_off_paid_plans, migrations.RunPython.noop)]
