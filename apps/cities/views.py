from django.db.models import Count, Q
from drf_spectacular.utils import OpenApiParameter, extend_schema, inline_serializer
from rest_framework import permissions, serializers, viewsets
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.common.permissions import IsPlatformAdmin
from apps.dashboard.models import AuditLog
from apps.dashboard.services import audit

from . import services
from .models import City
from .serializers import AdminCitySerializer, CitySerializer, LocateSerializer


class CitiesView(APIView):
    permission_classes = [permissions.AllowAny]

    @extend_schema(tags=["cities"], responses={200: CitySerializer(many=True)},
                   summary="The cities KaamNow works in (no login needed).")
    def get(self, request):
        return Response(CitySerializer(services.active_cities(), many=True).data)


class LocateCityView(APIView):
    permission_classes = [permissions.AllowAny]

    @extend_schema(
        tags=["cities"],
        parameters=[OpenApiParameter("latitude", float, required=True), OpenApiParameter("longitude", float, required=True)],
        responses={200: inline_serializer(name="LocateCity", fields={
            "served": serializers.BooleanField(),
            "city": CitySerializer(allow_null=True),
            "cities": CitySerializer(many=True),
        })},
        summary="Is this point in a city KaamNow works in? Call it when the customer picks a job location.",
        description="`served` is true inside a city, and also when no city is set up (no area limit). "
                    "`city.category_ids` lists the services offered there (null: all of them).",
    )
    def get(self, request):
        s = LocateSerializer(data=request.query_params)
        s.is_valid(raise_exception=True)
        cities = services.active_cities()
        city = services.city_for_point(s.validated_data["latitude"], s.validated_data["longitude"], cities)
        return Response({
            "served": city is not None or not cities,
            "city": CitySerializer(city).data if city else None,
            "cities": CitySerializer(cities, many=True).data,
        })


@extend_schema(tags=["admin"])
class AdminCityViewSet(viewsets.ModelViewSet):
    """Admins add cities and change their area, services and emergency fee. Cities are switched off, never deleted."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminCitySerializer
    http_method_names = ["get", "post", "patch"]
    pagination_class = None

    def get_queryset(self):
        return City.objects.prefetch_related("categories").annotate(
            total_requests=Count("requests", distinct=True),
            open_requests=Count("requests", filter=Q(requests__status="open"), distinct=True),
        )

    def perform_create(self, serializer):
        city = serializer.save()
        audit(self.request.user, AuditLog.Action.CITY_CHANGED, city, self.request, op="create", name=city.name)

    def perform_update(self, serializer):
        city = serializer.save()
        changes = {k: ([c.pk for c in v] if k == "categories" else str(v)) for k, v in serializer.validated_data.items()}
        audit(self.request.user, AuditLog.Action.CITY_CHANGED, city, self.request, op="update", changes=changes)
