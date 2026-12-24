from django.utils.translation import gettext as _
from rest_framework import serializers

from .models import SkillQuestion, SkillTestAttempt


class SkillTestRowSerializer(serializers.Serializer):
    category = serializers.IntegerField()
    category_name = serializers.CharField()
    status = serializers.ChoiceField(choices=["passed", "failed", "in_progress", "not_taken"])
    attempt_id = serializers.IntegerField(allow_null=True)
    correct = serializers.IntegerField(allow_null=True)
    total = serializers.IntegerField(allow_null=True)
    percent = serializers.IntegerField(allow_null=True)
    attempts = serializers.IntegerField()
    retry_at = serializers.DateTimeField(allow_null=True)


class StartSerializer(serializers.Serializer):
    category = serializers.IntegerField()


class SubmitSerializer(serializers.Serializer):
    answers = serializers.ListField(child=serializers.IntegerField(min_value=0, max_value=3), max_length=20,
                                    help_text="The chosen answer's position (from 0) for each question, in order.")


class QuizQuestionSerializer(serializers.ModelSerializer):
    """A question as the worker sees it: no right answer."""

    text = serializers.CharField(source="display_text")
    choices = serializers.ListField(source="display_choices", child=serializers.CharField())

    class Meta:
        model = SkillQuestion
        fields = ["id", "text", "choices"]


class AttemptSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source="category.display_name", read_only=True)
    questions = serializers.SerializerMethodField()
    percent = serializers.IntegerField(read_only=True)
    retry_at = serializers.SerializerMethodField()

    class Meta:
        model = SkillTestAttempt
        fields = ["id", "category", "category_name", "total", "correct", "percent", "passed", "expires_at",
                  "submitted_at", "retry_at", "questions"]

    def get_questions(self, obj) -> list[dict]:
        if obj.submitted_at is not None:
            return []
        from .services import questions

        return QuizQuestionSerializer(questions(obj), many=True).data

    def get_retry_at(self, obj) -> str | None:
        from .services import _retry_at, _settings

        value = _retry_at(obj, _settings())
        return serializers.DateTimeField().to_representation(value) if value else None


class AdminSkillQuestionSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source="category.name", read_only=True)

    class Meta:
        model = SkillQuestion
        fields = ["id", "category", "category_name", "text", "text_ur", "choices", "choices_ur", "correct_choice",
                  "is_active", "created_at", "updated_at"]
        read_only_fields = ["id", "created_at", "updated_at"]

    def _clean_list(self, value, field):
        if not isinstance(value, list) or not all(isinstance(v, str) for v in value):
            raise serializers.ValidationError({field: _("Give the answers as a list of text.")})
        return [v.strip() for v in value]

    def validate(self, attrs):
        choices = self._clean_list(attrs.get("choices", getattr(self.instance, "choices", [])), "choices")
        choices_ur = self._clean_list(attrs.get("choices_ur", getattr(self.instance, "choices_ur", [])), "choices_ur")
        if not 2 <= len(choices) <= 4 or not all(choices):
            raise serializers.ValidationError({"choices": _("Give 2 to 4 answers.")})
        if any(choices_ur) and (len(choices_ur) != len(choices) or not all(choices_ur)):
            raise serializers.ValidationError({"choices_ur": _("Give an Urdu answer for every answer, or none.")})
        correct = attrs.get("correct_choice", getattr(self.instance, "correct_choice", None))
        if correct is None or correct >= len(choices):
            raise serializers.ValidationError({"correct_choice": _("Pick one of the answers.")})
        attrs["choices"] = choices
        attrs["choices_ur"] = choices_ur if any(choices_ur) else []
        for key in ("text", "text_ur"):
            if key in attrs:
                attrs[key] = attrs[key].strip()
        return attrs


class AdminAttemptSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source="category.name", read_only=True)
    worker_name = serializers.CharField(source="worker.user.record_name", read_only=True)
    percent = serializers.IntegerField(read_only=True)

    class Meta:
        model = SkillTestAttempt
        fields = ["id", "worker", "worker_name", "category", "category_name", "correct", "total", "percent",
                  "passed", "created_at", "submitted_at"]
        read_only_fields = fields
