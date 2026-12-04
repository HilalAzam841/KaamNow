from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers

from apps.voicenotes.models import MAX_SECONDS
from apps.voicenotes.serializers import VoiceNoteSerializer

from .models import ChatMessage


class ChatMessageSerializer(serializers.ModelSerializer):
    is_mine = serializers.SerializerMethodField()
    voice = serializers.SerializerMethodField()

    class Meta:
        model = ChatMessage
        fields = ["id", "booking", "sender", "body", "voice", "is_read", "read_at", "is_mine", "created_at"]
        read_only_fields = fields

    def get_is_mine(self, obj) -> bool:
        request = self.context.get("request")
        return bool(request and obj.sender_id == request.user.pk)

    @extend_schema_field(VoiceNoteSerializer(allow_null=True))
    def get_voice(self, obj):
        return obj.voice_info()


class ChatMessageCreateSerializer(serializers.Serializer):
    body = serializers.CharField(max_length=2000, trim_whitespace=True)


class ChatVoiceUploadSerializer(serializers.Serializer):
    audio = serializers.FileField(help_text="m4a (AAC), ogg or webm (Opus), wav or mp3; up to 2 MB.")
    seconds = serializers.IntegerField(min_value=1, max_value=MAX_SECONDS, help_text="Length of the recording.")
