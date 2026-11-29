from django.http import FileResponse, Http404
from django.shortcuts import get_object_or_404
from drf_spectacular.utils import extend_schema
from rest_framework import status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.common.permissions import IsPlatformAdmin
from apps.dashboard.models import AuditLog
from apps.dashboard.services import audit
from apps.jobs.access import booking_for_participant
from apps.jobs.models import ServiceRequest

from . import services
from .models import RequestVoiceNote
from .serializers import VoiceNoteSerializer, VoiceNoteUploadSerializer


def _stream(note):
    response = FileResponse(note.audio.open("rb"), content_type=note.content_type)
    response["Content-Disposition"] = f'inline; filename="voice-note-{note.request_id}"'
    response["Cache-Control"] = "private, no-store"
    return response


def _own_request(user, pk):
    """The job if `user` posted it, otherwise 404 (ids cannot be probed)."""
    return get_object_or_404(ServiceRequest, pk=pk, customer=user)


class RequestVoiceNoteView(APIView):
    """The customer's voice note on their own job: upload (replaces), play, remove."""

    parser_classes = [MultiPartParser, FormParser]
    throttle_scope = "voice_notes"

    @extend_schema(tags=["requests"], responses={(200, "audio/mp4"): bytes}, summary="Play my voice note")
    def get(self, request, pk):
        note = get_object_or_404(RequestVoiceNote, request=_own_request(request.user, pk))
        return _stream(note)

    @extend_schema(tags=["requests"], request={"multipart/form-data": VoiceNoteUploadSerializer},
                   responses={201: VoiceNoteSerializer},
                   summary="Add a voice note describing the problem (only the booked worker will hear it)")
    def post(self, request, pk):
        req = _own_request(request.user, pk)
        s = VoiceNoteUploadSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        note = services.save_voice_note(req, request.user, s.validated_data["audio"], s.validated_data["seconds"])
        return Response({"seconds": note.seconds, "content_type": note.content_type,
                         "url": f"/api/v1/requests/{req.pk}/voice-note/"}, status=status.HTTP_201_CREATED)

    @extend_schema(tags=["requests"], request=None, responses={204: None}, summary="Remove my voice note")
    def delete(self, request, pk):
        services.delete_voice_note(_own_request(request.user, pk), request.user)
        return Response(status=status.HTTP_204_NO_CONTENT)


class BookingVoiceNoteView(APIView):
    """The booked worker (or the customer) plays the voice note of the booking's job."""

    @extend_schema(tags=["bookings"], responses={(200, "audio/mp4"): bytes},
                   summary="Play the customer's voice note (booking customer and worker only)")
    def get(self, request, booking_id):
        booking = booking_for_participant(request.user, booking_id)
        note = RequestVoiceNote.objects.filter(request_id=booking.request_id).first()
        if note is None:
            raise Http404
        return _stream(note)


class AdminRequestVoiceNoteView(APIView):
    permission_classes = [IsPlatformAdmin]

    @extend_schema(tags=["admin"], responses={(200, "audio/mp4"): bytes}, summary="Playing a voice note is audited")
    def get(self, request, pk):
        note = get_object_or_404(RequestVoiceNote, request_id=pk)
        audit(request.user, AuditLog.Action.VOICE_NOTE_PLAYED, note.request, request)
        return _stream(note)
