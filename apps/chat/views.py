from django.http import FileResponse, Http404
from drf_spectacular.utils import extend_schema
from rest_framework import generics, status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.jobs.access import booking_for_participant

from . import services
from .models import ChatMessage
from .serializers import ChatMessageCreateSerializer, ChatMessageSerializer, ChatVoiceUploadSerializer


class BookingMessagesView(generics.ListAPIView):
    """GET: conversation history (newest first). POST: send a message. Participants only."""

    serializer_class = ChatMessageSerializer

    def get_throttles(self):
        if self.request.method == "POST":
            self.throttle_scope = "chat"
        return super().get_throttles()

    def get_queryset(self):
        if getattr(self, "swagger_fake_view", False):
            return ChatMessage.objects.none()
        booking = booking_for_participant(self.request.user, self.kwargs["booking_id"])
        return ChatMessage.objects.filter(booking=booking).order_by("-created_at", "-id")

    @extend_schema(tags=["chat"])
    def get(self, request, *args, **kwargs):
        return super().get(request, *args, **kwargs)

    @extend_schema(tags=["chat"], request=ChatMessageCreateSerializer, responses={201: ChatMessageSerializer})
    def post(self, request, booking_id):
        booking = booking_for_participant(request.user, booking_id)
        serializer = ChatMessageCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        message = services.send_message(booking, request.user, serializer.validated_data["body"])
        return Response(ChatMessageSerializer(message, context={"request": request}).data,
                        status=status.HTTP_201_CREATED)


class BookingMessagesReadView(APIView):
    @extend_schema(tags=["chat"], request=None, responses={200: dict},
                   summary="Mark the other party's messages as read")
    def post(self, request, booking_id):
        booking = booking_for_participant(request.user, booking_id)
        return Response({"marked_read": services.mark_read(booking, request.user)})


class BookingVoiceMessageView(APIView):
    """POST: send a recorded voice message in the booking chat. Participants only."""

    parser_classes = [MultiPartParser, FormParser]
    throttle_scope = "voice_notes"

    @extend_schema(tags=["chat"], request={"multipart/form-data": ChatVoiceUploadSerializer},
                   responses={201: ChatMessageSerializer}, summary="Send a voice message")
    def post(self, request, booking_id):
        booking = booking_for_participant(request.user, booking_id)
        s = ChatVoiceUploadSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        message = services.send_voice_message(booking, request.user, s.validated_data["audio"],
                                              s.validated_data["seconds"])
        return Response(ChatMessageSerializer(message, context={"request": request}).data,
                        status=status.HTTP_201_CREATED)


class ChatVoiceFileView(APIView):
    """GET: play a voice message. Only the booking's customer and worker."""

    @extend_schema(tags=["chat"], responses={(200, "audio/mp4"): bytes}, summary="Play a voice message")
    def get(self, request, booking_id, message_id):
        booking = booking_for_participant(request.user, booking_id)
        message = ChatMessage.objects.filter(booking=booking, pk=message_id).first()
        if message is None or not message.audio:
            raise Http404
        response = FileResponse(message.audio.open("rb"), content_type=message.audio_content_type)
        response["Content-Disposition"] = f'inline; filename="voice-message-{message.pk}"'
        response["Cache-Control"] = "private, no-store"
        return response
