from django.core.exceptions import ValidationError
from django.db import models
from django.utils.translation import get_language, gettext_lazy as _

from apps.common.models import TimeStampedModel


def _urdu():
    return (get_language() or "").startswith("ur")


class SkillQuestion(TimeStampedModel):
    """A multiple-choice question for one service, written by admins."""

    category = models.ForeignKey("catalog.ServiceCategory", on_delete=models.CASCADE, related_name="skill_questions")
    text = models.CharField(max_length=300)
    text_ur = models.CharField("Urdu question", max_length=300, blank=True)
    choices = models.JSONField(help_text="2 to 4 answers.")
    choices_ur = models.JSONField(default=list, blank=True, help_text="The same answers in Urdu, in the same order.")
    correct_choice = models.PositiveSmallIntegerField(help_text="Position of the right answer, from 0.")
    is_active = models.BooleanField(default=True, db_index=True)

    class Meta:
        ordering = ["category__sort_order", "id"]

    def __str__(self):
        return self.text

    def clean(self):
        if not isinstance(self.choices, list) or not 2 <= len(self.choices) <= 4:
            raise ValidationError({"choices": _("Give 2 to 4 answers.")})
        if self.choices_ur and len(self.choices_ur) != len(self.choices):
            raise ValidationError({"choices_ur": _("Give an Urdu answer for every answer, or none.")})
        if self.correct_choice >= len(self.choices):
            raise ValidationError({"correct_choice": _("Pick one of the answers.")})

    @property
    def display_text(self):
        return self.text_ur if self.text_ur and _urdu() else self.text

    @property
    def display_choices(self):
        return list(self.choices_ur) if self.choices_ur and _urdu() else list(self.choices)


class SkillTestAttempt(TimeStampedModel):
    """One go at a service's skills test. The questions are picked at random when it starts."""

    worker = models.ForeignKey("accounts.WorkerProfile", on_delete=models.CASCADE, related_name="skill_tests")
    category = models.ForeignKey("catalog.ServiceCategory", on_delete=models.CASCADE, related_name="skill_tests")
    question_ids = models.JSONField(default=list)
    answers = models.JSONField(default=list, blank=True)
    correct = models.PositiveSmallIntegerField(default=0)
    total = models.PositiveSmallIntegerField(default=0)
    passed = models.BooleanField(null=True, help_text="Empty while the test is being taken.")
    expires_at = models.DateTimeField()
    submitted_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-created_at"]
        indexes = [models.Index(fields=["worker", "category", "-created_at"])]

    def __str__(self):
        return f"{self.worker} - {self.category} ({self.correct}/{self.total})"

    @property
    def percent(self):
        return round(self.correct * 100 / self.total) if self.total else 0
