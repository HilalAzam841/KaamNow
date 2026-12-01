from django.db.models import Case, IntegerField, Value, When
from drf_spectacular.utils import OpenApiParameter, extend_schema
from rest_framework import generics, status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.common.permissions import IsPlatformAdmin
from apps.dashboard.models import AuditLog
from apps.dashboard.services import audit

from . import services
from .models import SupportConversation, SupportMessage
from .serializers import (
    AdminSupportConversationDetailSerializer,
    AdminSupportConversationSerializer,
    MySupportChatSerializer,
    SupportConversationSerializer,
    SupportMessageCreateSerializer,
    SupportMessageSerializer,
)


class MySupportChatView(APIView):
    @extend_schema(tags=["support chat"], responses={200: MySupportChatSerializer},
                   summary="The user's chat with KaamNow support (null until they first write).")
    def get(self, request):
        conversation = services.conversation_for(request.user)
        return Response({"conversation": SupportConversationSerializer(conversation).data if conversation else None})


class MySupportMessagesView(generics.ListAPIView):
    """GET: the user's support messages (newest first). POST: write to KaamNow support."""

    serializer_class = SupportMessageSerializer

    def get_throttles(self):
        if self.request.method == "POST":
            self.throttle_scope = "chat"
        return super().get_throttles()

    def get_queryset(self):
        if getattr(self, "swagger_fake_view", False):
            return SupportMessage.objects.none()
        return SupportMessage.objects.select_related("sender").filter(
            conversation__user=self.request.user).order_by("-created_at", "-id")

    @extend_schema(tags=["support chat"])
    def get(self, request, *args, **kwargs):
        return super().get(request, *args, **kwargs)

    @extend_schema(tags=["support chat"], request=SupportMessageCreateSerializer,
                   responses={201: SupportMessageSerializer},
                   summary="Send a message to KaamNow support. Opens the chat again if it was closed.")
    def post(self, request):
        s = SupportMessageCreateSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        message = services.user_send(request.user, s.validated_data["body"])
        return Response(SupportMessageSerializer(message).data, status=status.HTTP_201_CREATED)


class MySupportReadView(APIView):
    @extend_schema(tags=["support chat"], request=None, responses={200: dict},
                   summary="Mark KaamNow's replies as read.")
    def post(self, request):
        conversation = services.conversation_for(request.user)
        if conversation is not None:
            services.mark_read_by_user(conversation)
        return Response({"ok": True})


# ---------------------------------------------------------------------------
# Admin
# ---------------------------------------------------------------------------
@extend_schema(tags=["admin"], parameters=[
    OpenApiParameter("status", str, enum=["waiting", "open", "closed"], description="Filter by status"),
])
class AdminSupportChatViewSet(viewsets.ReadOnlyModelViewSet):
    """Support chats. Waiting chats come first, the longest-waiting at the top."""

    permission_classes = [IsPlatformAdmin]
    search_fields = ["user__phone", "user__full_name"]

    def get_serializer_class(self):
        if self.action == "retrieve":
            return AdminSupportConversationDetailSerializer
        if self.action in ("messages", "reply"):
            return SupportMessageSerializer
        return AdminSupportConversationSerializer

    def get_queryset(self):
        qs = SupportConversation.objects.select_related("user")
        wanted = self.request.query_params.get("status")
        if wanted in SupportConversation.Status.values:
            qs = qs.filter(status=wanted)
        if wanted == SupportConversation.Status.WAITING:
            return qs.order_by("last_message_at", "id")
        return qs.annotate(waiting_first=Case(
            When(status=SupportConversation.Status.WAITING, then=Value(0)), default=Value(1),
            output_field=IntegerField())).order_by("waiting_first", "-last_message_at", "-id")

    @extend_schema(responses={200: dict}, summary="How many chats are waiting for an answer.")
    @action(detail=False, methods=["get"])
    def counts(self, request):
        waiting = SupportConversation.objects.filter(status=SupportConversation.Status.WAITING).count()
        return Response({"waiting": waiting})

    @extend_schema(responses={200: SupportMessageSerializer(many=True)},
                   summary="The chat's messages (newest first). Opening them marks the user's messages read.")
    @action(detail=True, methods=["get"])
    def messages(self, request, pk=None):
        conversation = self.get_object()
        services.mark_read_by_admin(conversation)
        qs = conversation.messages.select_related("sender").order_by("-created_at", "-id")
        page = self.paginate_queryset(qs)
        return self.get_paginated_response(SupportMessageSerializer(page, many=True).data)

    @extend_schema(request=SupportMessageCreateSerializer, responses={201: SupportMessageSerializer},
                   summary="Reply as KaamNow support. The user is told.")
    @action(detail=True, methods=["post"])
    def reply(self, request, pk=None):
        s = SupportMessageCreateSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        message = services.admin_reply(self.get_object(), request.user, s.validated_data["body"])
        return Response(SupportMessageSerializer(message).data, status=status.HTTP_201_CREATED)

    @extend_schema(request=None, responses={200: AdminSupportConversationSerializer},
                   summary="Close the chat. It opens again if the user writes. Audited.")
    @action(detail=True, methods=["post"])
    def close(self, request, pk=None):
        conversation = services.close(self.get_object(), request.user)
        audit(request.user, AuditLog.Action.SUPPORT_CHAT_CLOSED, conversation, request)
        return Response(AdminSupportConversationSerializer(conversation).data)
