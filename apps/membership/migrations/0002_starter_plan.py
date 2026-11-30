from decimal import Decimal

from django.db import migrations


def add_plan(apps, schema_editor):
    Plan = apps.get_model("membership", "MembershipPlan")
    if not Plan.objects.exists():
        Plan.objects.create(
            name="KaamNow Plus", name_ur="کام ناؤ پلس",
            description="10% off every job (up to Rs 300), no emergency fee, and your jobs shown first to workers.",
            description_ur="ہر کام پر 10% رعایت (300 روپے تک)، ایمرجنسی فیس نہیں، اور آپ کے کام کاریگروں کو سب سے پہلے دکھائے جاتے ہیں۔",
            price=Decimal("499"), duration_days=30, discount_percent=Decimal("10"),
            max_discount_per_job=Decimal("300"), covers_emergency_fee=True, priority=True,
        )


class Migration(migrations.Migration):
    dependencies = [("membership", "0001_initial")]
    operations = [migrations.RunPython(add_plan, migrations.RunPython.noop)]
