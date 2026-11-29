from rest_framework import serializers

from .models import MAX_SECONDS


class VoiceNoteUploadSerializer(serializers.Serializer):
    audio = serializers.FileField(help_text="m4a (AAC), ogg or webm (Opus), wav or mp3; up to 2 MB.")
    seconds = serializers.IntegerField(min_value=1, max_value=MAX_SECONDS, help_text="Length of the recording.")


class VoiceNoteSerializer(serializers.Serializer):
    seconds = serializers.IntegerField()
    content_type = serializers.CharField()
    url = serializers.CharField(help_text="Authenticated download path.")
