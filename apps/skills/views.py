from django.shortcuts import get_object_or_404
from drf_spectacular.utils import extend_schema, inline_serializer
from rest_framework import mixins, serializers, status, viewsets
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.billing.models import PlatformSettings
from apps.catalog.models import ServiceCategory
from apps.common.permissions import IsPlatformAdmin, IsWorker
from apps.dashboard.models import AuditLog
from apps.dashboard.services import audit

from . import services
from .models import SkillQuestion, SkillTestAttempt
from .serializers import (
    AdminAttemptSerializer,
    AdminSkillQuestionSerializer,
    AttemptSerializer,
    SkillTestRowSerializer,
    StartSerializer,
    SubmitSerializer,
)


def _worker(request):
    return request.user.worker_profile


class MySkillTestsView(APIView):
    permission_classes = [IsWorker]

    @extend_schema(tags=["skills"], responses={200: inline_serializer(name="MySkillTests", fields={
        "enabled": serializers.BooleanField(),
        "questions": serializers.IntegerField(),
        "pass_percent": serializers.IntegerField(),
        "minutes": serializers.IntegerField(),
        "tests": SkillTestRowSerializer(many=True),
    })}, summary="Your skills tests: one per service that has questions, and how you did.")
    def get(self, request):
        platform = PlatformSettings.load()
        return Response({
            "enabled": platform.skill_test_enabled,
            "questions": platform.skill_test_questions,
            "pass_percent": platform.skill_test_pass_percent,
            "minutes": int(services.TIME_LIMIT.total_seconds() // 60),
            "tests": SkillTestRowSerializer(services.status(_worker(request), platform), many=True).data,
        })


class StartSkillTestView(APIView):
    permission_classes = [IsWorker]

    @extend_schema(tags=["skills"], request=StartSerializer, responses={201: AttemptSerializer},
                   summary="Start (or carry on) a service's skills test. The questions come without the answers.")
    def post(self, request):
        s = StartSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        category = get_object_or_404(ServiceCategory, pk=s.validated_data["category"])
        attempt = services.start(_worker(request), category)
        return Response(AttemptSerializer(attempt).data, status=status.HTTP_201_CREATED)


class SubmitSkillTestView(APIView):
    permission_classes = [IsWorker]

    @extend_schema(tags=["skills"], request=SubmitSerializer, responses={200: AttemptSerializer},
                   summary="Hand in your answers. Returns your score and whether you passed.")
    def post(self, request, pk):
        attempt = get_object_or_404(SkillTestAttempt, pk=pk, worker=_worker(request))
        s = SubmitSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        attempt = services.submit(_worker(request), attempt, s.validated_data["answers"])
        return Response(AttemptSerializer(attempt).data)


@extend_schema(tags=["admin"])
class AdminSkillQuestionViewSet(viewsets.ModelViewSet):
    """Questions for each service's skills test. Switch a question off instead of deleting it."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminSkillQuestionSerializer
    http_method_names = ["get", "post", "patch"]
    filterset_fields = ["category", "is_active"]
    pagination_class = None
    queryset = SkillQuestion.objects.select_related("category")

    def perform_create(self, serializer):
        q = serializer.save()
        audit(self.request.user, AuditLog.Action.SKILL_QUESTION_CHANGED, q, self.request, op="create",
              category=q.category_id)

    def perform_update(self, serializer):
        q = serializer.save()
        audit(self.request.user, AuditLog.Action.SKILL_QUESTION_CHANGED, q, self.request, op="update",
              changes={k: str(v) for k, v in serializer.validated_data.items()})


@extend_schema(tags=["admin"])
class AdminSkillTestViewSet(mixins.ListModelMixin, viewsets.GenericViewSet):
    """Every skills test taken, newest first."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminAttemptSerializer
    filterset_fields = ["worker", "category", "passed"]
    queryset = SkillTestAttempt.objects.select_related("worker__user", "category").filter(submitted_at__isnull=False)
