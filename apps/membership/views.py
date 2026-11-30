from decimal import Decimal

from django.db.models import Sum
from drf_spectacular.utils import extend_schema
from rest_framework import generics, mixins, permissions, status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.common.permissions import IsCustomer, IsPlatformAdmin
from apps.dashboard.models import AuditLog
from apps.dashboard.services import audit

from . import services
from .models import CustomerMembership, MembershipPlan
from .serializers import (
    AdminMembershipPlanSerializer,
    AdminMembershipSerializer,
    BuyMembershipResponseSerializer,
    BuyMembershipSerializer,
    MembershipPlanSerializer,
    MembershipSerializer,
    MyMembershipSerializer,
)


@extend_schema(tags=["membership"], summary="Membership plans customers can buy.")
class PlanListView(generics.ListAPIView):
    serializer_class = MembershipPlanSerializer
    permission_classes = [permissions.AllowAny]
    pagination_class = None
    queryset = MembershipPlan.objects.filter(is_active=True)


class MyMembershipView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["membership"], responses={200: MyMembershipSerializer},
                   summary="The customer's membership now, what it has saved, and past memberships.")
    def get(self, request):
        from apps.billing.models import Payment

        active = services.active_membership(request.user)
        saved = Decimal("0")
        if active is not None:
            saved = Payment.objects.filter(
                payer=request.user, purpose=Payment.Purpose.BOOKING, status=Payment.Status.COMPLETED,
                confirmed_at__gte=active.starts_at,
            ).aggregate(s=Sum("member_discount"))["s"] or Decimal("0")
        history = CustomerMembership.objects.select_related("plan").filter(
            customer=request.user).exclude(status=CustomerMembership.Status.CANCELLED)[:12]
        return Response({
            "active": MembershipSerializer(active).data if active else None,
            "saved": f"{saved:.2f}",
            "history": MembershipSerializer(history, many=True).data,
        })

    @extend_schema(tags=["membership"], request=BuyMembershipSerializer, responses={201: BuyMembershipResponseSerializer},
                   summary="Buy or renew a plan. Returns the gateway checkout; the plan starts once the payment is "
                           "verified. Renewing the same plan adds the days on top of what is left.")
    def post(self, request):
        s = BuyMembershipSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        membership, checkout = services.buy(request.user, s.validated_data["plan"], s.validated_data["method"])
        return Response({"membership": MembershipSerializer(membership).data, "checkout": checkout},
                        status=status.HTTP_201_CREATED)


# ---------------------------------------------------------------------------
# Admin
# ---------------------------------------------------------------------------
@extend_schema(tags=["admin"])
class AdminMembershipPlanViewSet(mixins.ListModelMixin, mixins.RetrieveModelMixin, mixins.CreateModelMixin,
                                 mixins.UpdateModelMixin, viewsets.GenericViewSet):
    """Membership plans. Switch a plan off instead of deleting it; members keep it until it ends."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminMembershipPlanSerializer
    http_method_names = ["get", "post", "patch"]
    pagination_class = None
    queryset = MembershipPlan.objects.all()

    def perform_create(self, serializer):
        plan = serializer.save()
        audit(self.request.user, AuditLog.Action.MEMBERSHIP_CHANGED, plan, self.request, op="create_plan")

    def perform_update(self, serializer):
        plan = serializer.save()
        audit(self.request.user, AuditLog.Action.MEMBERSHIP_CHANGED, plan, self.request, op="update_plan",
              changes={k: str(v) for k, v in serializer.validated_data.items()})


@extend_schema(tags=["admin"])
class AdminMembershipViewSet(viewsets.ReadOnlyModelViewSet):
    """Customers' memberships. Waiting for payment: `?status=pending_payment`."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminMembershipSerializer
    filterset_fields = ["status", "plan", "customer"]
    search_fields = ["customer__phone", "customer__full_name"]
    queryset = CustomerMembership.objects.select_related("plan", "customer", "payment")

    @extend_schema(request=None, responses={200: AdminMembershipSerializer},
                   summary="Activate a membership paid another way (e.g. at the office). Audited.")
    @action(detail=True, methods=["post"])
    def activate(self, request, pk=None):
        membership = services.admin_activate(self.get_object(), request.user)
        audit(request.user, AuditLog.Action.MEMBERSHIP_CHANGED, membership, request, op="activate",
              plan=membership.plan_id)
        return Response(AdminMembershipSerializer(membership).data)
