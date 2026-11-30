from decimal import Decimal

from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models
from django.utils.text import slugify
from django.utils.translation import get_language

from apps.common.models import TimeStampedModel
from apps.jobs.models import LAT_VALIDATORS, LNG_VALIDATORS


class City(TimeStampedModel):
    """A city KaamNow works in: a centre point and a radius around it.

    Jobs can only be posted inside an active city. Each city can limit which service categories
    are offered there and charge its own emergency fee.
    """

    name = models.CharField(max_length=80, unique=True)
    name_ur = models.CharField("Urdu name", max_length=80, blank=True, help_text="Shown to users who picked Urdu.")
    slug = models.SlugField(max_length=90, unique=True)
    latitude = models.DecimalField(max_digits=9, decimal_places=6, validators=LAT_VALIDATORS)
    longitude = models.DecimalField(max_digits=9, decimal_places=6, validators=LNG_VALIDATORS)
    radius_km = models.DecimalField(
        max_digits=5, decimal_places=1, default=Decimal("40.0"),
        validators=[MinValueValidator(Decimal("5")), MaxValueValidator(Decimal("150"))],
        help_text="Jobs within this distance of the centre are in this city.",
    )
    is_active = models.BooleanField(default=True, db_index=True, help_text="Off: no new jobs can be posted here.")
    categories = models.ManyToManyField(
        "catalog.ServiceCategory", blank=True, related_name="cities",
        help_text="Services offered here. Leave empty to offer every active service.",
    )
    emergency_fee = models.DecimalField(
        max_digits=10, decimal_places=2, null=True, blank=True, validators=[MinValueValidator(Decimal("0"))],
        help_text="Emergency fee in this city. Empty: the fee from Settings.",
    )
    sort_order = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["sort_order", "name"]
        verbose_name_plural = "cities"

    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = slugify(self.name)
        super().save(*args, **kwargs)

    def __str__(self):
        return self.name

    @property
    def display_name(self):
        if self.name_ur and (get_language() or "").startswith("ur"):
            return self.name_ur
        return self.name
