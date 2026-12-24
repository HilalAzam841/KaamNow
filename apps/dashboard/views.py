import mimetypes
from datetime import timedelta
from decimal import Decimal

from django.db.models import Avg, Count, Prefetch, Q, Sum
from django.db.models.functions import TruncDate, TruncMonth
from django.http import FileResponse
from django.shortcuts import get_object_or_404
from django.utils import timezone
from django.utils import timezone as _tz
from drf_spectacular.utils import OpenApiParameter, extend_schema
from rest_framework import generics, status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.accounts import services as account_services
from apps.accounts.models import User, WorkerDocument, WorkerProfile
from apps.accounts.serializers import AdminWorkerSerializer
from apps.billing import services as billing_services
from apps.billing import refunds, wallet
from apps.billing.models import (
    Commission,
    FeaturedListing,
    FeaturedPlan,
    LedgerEntry,
    Payment,
    PlatformSettings,
    Refund,
    SubscriptionPlan,
    WorkerSettlement,
    WorkerSubscription,
)
from apps.billing.serializers import (
    AdminPaymentSerializer,
    RefundRequestSerializer,
    RefundSerializer,
    ResolvePaymentSerializer,
    CommissionSerializer,
    MarkPayoutPaidSerializer,
    RecordCommissionSerializer,
    RejectPayoutSerializer,
    SettlementSerializer,
    WorkerBalanceSerializer,
    FeaturedListingSerializer,
    FeaturedPlanSerializer,
    PlatformSettingsSerializer,
    SubscriptionPlanSerializer,
    WorkerSubscriptionSerializer,
)
from apps.catalog.models import ServiceCategory, WorkerService
from apps.cities.models import City
from apps.common.permissions import IsPlatformAdmin
from apps.jobs.models import Booking, ServiceRequest
from apps.jobs.serializers import BookingSerializer, ServiceRequestSerializer
from apps.membership.models import CustomerMembership
from apps.support import services as support_services
from apps.support.models import Complaint
from apps.support.serializers import AdminComplaintSerializer, ComplaintStatusSerializer

from .models import AuditLog
from .serializers import (
    AdminUserSerializer,
    AuditLogSerializer,
    DateRangeSerializer,
    RejectWorkerSerializer,
    SuspendUserSerializer,
)
from .progress import PERIODS, progress
from .services import audit

ZERO = Decimal("0.00")


def money(value):
    """Monetary values are always returned as fixed-point strings, never floats."""
    return str(Decimal(value or 0).quantize(Decimal("0.01")))
DATE_PARAMS = [OpenApiParameter("date_from", str), OpenApiParameter("date_to", str)]


class AdminAPIView(APIView):
    permission_classes = [IsPlatformAdmin]


def _date_filter(request, field="created_at"):
    rng = DateRangeSerializer(data=request.query_params)
    rng.is_valid(raise_exception=True)
    q = Q()
    if rng.validated_data.get("date_from"):
        q &= Q(**{f"{field}__date__gte": rng.validated_data["date_from"]})
    if rng.validated_data.get("date_to"):
        q &= Q(**{f"{field}__date__lte": rng.validated_data["date_to"]})
    return q


def _count_by(qs, field):
    return {row[field]: row["n"] for row in qs.values(field).annotate(n=Count("id")).order_by(field)}


class DashboardView(AdminAPIView):
    @extend_schema(tags=["admin"], responses={200: dict})
    def get(self, request):
        today = timezone.localdate()
        commissions = Commission.objects.aggregate(total=Sum("commission_amount"), gross=Sum("gross_amount"))
        return Response({
            "users": _count_by(User.objects.filter(deleted_at__isnull=True), "role"),
            "suspended_users": User.objects.filter(is_suspended=True).count(),
            "workers": {
                **_count_by(WorkerProfile.objects.filter(user__deleted_at__isnull=True), "verification_status"),
                "online": WorkerProfile.objects.filter(is_available=True, verification_status="verified").count(),
            },
            "requests": _count_by(ServiceRequest.objects.all(), "status"),
            "bookings": _count_by(Booking.objects.all(), "status"),
            "bookings_today": Booking.objects.filter(created_at__date=today).count(),
            "gross_booking_value": money(commissions["gross"]),
            "total_commission": money(commissions["total"]),
            "commission_rate_percent": money(PlatformSettings.load().commission_percent),
        })


@extend_schema(tags=["admin"])
class PendingWorkersView(generics.ListAPIView):
    """Workers waiting for an admin to approve them, oldest first."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminWorkerSerializer
    search_fields = ["user__full_name", "user__phone", "cnic_number"]

    def get_queryset(self):
        return (
            WorkerProfile.objects.filter(
                verification_status=WorkerProfile.VerificationStatus.PENDING, user__deleted_at__isnull=True)
            .select_related("user").prefetch_related("documents", "services__category").order_by("created_at")
        )


@extend_schema(tags=["admin"], parameters=[
    OpenApiParameter("status", str, enum=["pending", "verified", "rejected"],
                     description="Waiting for approval (default), approved or rejected."),
])
class AdminWorkersView(PendingWorkersView):
    """Every worker by approval status, so an admin can also undo a decision."""

    def get_queryset(self):
        wanted = self.request.query_params.get("status") or WorkerProfile.VerificationStatus.PENDING
        if wanted not in WorkerProfile.VerificationStatus.values:
            raise ValidationError({"status": "Use pending, verified or rejected."})
        qs = WorkerProfile.objects.filter(
            verification_status=wanted, user__deleted_at__isnull=True,
        ).select_related("user").prefetch_related("documents", "services__category")
        # Waiting: oldest first, so nobody is forgotten. Decided: the latest decision first.
        return qs.order_by("created_at") if wanted == WorkerProfile.VerificationStatus.PENDING else qs.order_by(
            "-updated_at")


@extend_schema(tags=["admin"])
class AdminWorkerDetailView(generics.RetrieveAPIView):
    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminWorkerSerializer
    queryset = WorkerProfile.objects.select_related("user").prefetch_related("documents", "services__category")


class VerifyWorkerView(AdminAPIView):
    @extend_schema(tags=["admin"], request=None, responses={200: AdminWorkerSerializer})
    def post(self, request, pk):
        worker = get_object_or_404(WorkerProfile, pk=pk)
        worker = account_services.verify_worker(worker, request.user, request)
        return Response(AdminWorkerSerializer(worker).data)


class RejectWorkerView(AdminAPIView):
    @extend_schema(tags=["admin"], request=RejectWorkerSerializer, responses={200: AdminWorkerSerializer})
    def post(self, request, pk):
        worker = get_object_or_404(WorkerProfile, pk=pk)
        serializer = RejectWorkerSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        worker = account_services.reject_worker(worker, request.user, serializer.validated_data["reason"], request)
        return Response(AdminWorkerSerializer(worker).data)


class WorkerDocumentFileView(AdminAPIView):
    """Streams a private CNIC/verification document to an admin. Every view is audited."""

    @extend_schema(tags=["admin"], responses={(200, "application/octet-stream"): bytes})
    def get(self, request, pk):
        document = get_object_or_404(WorkerDocument, pk=pk)
        audit(request.user, AuditLog.Action.DOCUMENT_VIEWED, document, request, worker_id=document.worker_id)
        content_type = mimetypes.guess_type(document.file.name)[0] or "application/octet-stream"
        response = FileResponse(document.file.open("rb"), content_type=content_type)
        response["Content-Disposition"] = f'inline; filename="document-{document.pk}"'
        response["Cache-Control"] = "no-store"
        return response


PLACE_PARAMS = [
    OpenApiParameter("city", str, description="City id, or 'none' for users with no city."),
    OpenApiParameter("area", str, description="Area inside the city, e.g. 'Gulberg' (any letter case)."),
]


def _place_filter(request, qs, with_area=True):
    """Narrow users to ?city= (id or 'none') and ?area=."""
    city = (request.query_params.get("city") or "").strip()
    if city == "none":
        qs = qs.filter(city__isnull=True)
    elif city:
        if not city.isdigit():
            raise ValidationError({"city": "Use a city id or 'none'."})
        qs = qs.filter(city_id=int(city))
    area = (request.query_params.get("area") or "").strip() if with_area else ""
    if area:
        qs = qs.filter(area__iexact=area)
    return qs


def _category_filter(request, qs):
    """Narrow to workers offering ?category= (a service category slug)."""
    slug = (request.query_params.get("category") or "").strip()
    if slug:
        ids = WorkerService.objects.filter(category__slug=slug, is_active=True).values("worker__user_id")
        qs = qs.filter(role=User.Role.WORKER, pk__in=ids)
    return qs


@extend_schema(tags=["admin"], parameters=[
    *PLACE_PARAMS, OpenApiParameter("category", str, description="Workers offering this service (category slug)."),
    OpenApiParameter("deleted", bool, description="true: only deleted accounts (default: only open ones)."),
])
class AdminUsersView(generics.ListAPIView):
    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminUserSerializer
    filterset_fields = ["role", "is_suspended", "is_active"]
    search_fields = ["full_name", "phone", "email", "deletion__full_name", "deletion__cnic_number"]

    def get_queryset(self):
        deleted = self.request.query_params.get("deleted", "").lower() == "true"
        qs = User.objects.filter(deleted_at__isnull=not deleted).select_related("city", "deletion").prefetch_related(
            Prefetch("worker_profile__services",
                     queryset=WorkerService.objects.filter(is_active=True).select_related("category")),
        ).order_by("-date_joined")
        return _category_filter(self.request, _place_filter(self.request, qs))


def _role_counts(qs):
    return qs.aggregate(
        total=Count("pk"),
        customers=Count("pk", filter=Q(role=User.Role.CUSTOMER)),
        workers=Count("pk", filter=Q(role=User.Role.WORKER)),
        admins=Count("pk", filter=Q(role=User.Role.ADMIN)),
        suspended=Count("pk", filter=Q(is_suspended=True)),
    )


@extend_schema(tags=["admin"], parameters=PLACE_PARAMS, responses={200: dict})
class AdminUserStatsView(AdminAPIView):
    """Counts for the Users screen: by role, by city, by area (when a city is picked) and workers per service.

    Role and service counts follow ?city= and ?area=; the city list always covers everyone.
    """

    def get(self, request):
        accounts = User.objects.filter(deleted_at__isnull=True)
        people = accounts.filter(role__in=[User.Role.CUSTOMER, User.Role.WORKER])
        scoped = _place_filter(request, accounts)
        by_place = dict(customers=Count("pk", filter=Q(role=User.Role.CUSTOMER)),
                        workers=Count("pk", filter=Q(role=User.Role.WORKER)), total=Count("pk"))

        city_rows = {r["city"]: r for r in people.values("city").annotate(**by_place)}
        cities = []
        for city in City.objects.order_by("sort_order", "name"):
            row = city_rows.get(city.pk, {})
            cities.append({"id": city.pk, "name": city.display_name, "is_active": city.is_active,
                           "customers": row.get("customers", 0), "workers": row.get("workers", 0),
                           "total": row.get("total", 0)})
        none = city_rows.get(None, {})
        no_city = {"customers": none.get("customers", 0), "workers": none.get("workers", 0),
                   "total": none.get("total", 0)}

        areas = []
        city_param = (request.query_params.get("city") or "").strip()
        if city_param:
            in_city = _place_filter(request, people, with_area=False)
            groups = {}
            for r in in_city.exclude(area="").values("area").annotate(**by_place):
                key = r["area"].strip().lower()
                g = groups.setdefault(key, {"area": r["area"].strip(), "customers": 0, "workers": 0, "total": 0})
                for k in ("customers", "workers", "total"):
                    g[k] += r[k]
            areas = sorted(groups.values(), key=lambda g: (-g["total"], g["area"].lower()))
            unknown = in_city.filter(area="").count()
            if unknown:
                areas.append({"area": "", "customers": in_city.filter(area="", role=User.Role.CUSTOMER).count(),
                              "workers": in_city.filter(area="", role=User.Role.WORKER).count(), "total": unknown})

        worker_ids = scoped.filter(role=User.Role.WORKER).values("pk")
        categories = [
            {"slug": c.slug, "name": c.display_name, "workers": c.workers}
            for c in ServiceCategory.objects.filter(is_active=True).annotate(workers=Count(
                "worker_services__worker__user", distinct=True,
                filter=Q(worker_services__is_active=True, worker_services__worker__user__in=worker_ids),
            )).order_by("sort_order", "name")
        ]
        return Response({**_role_counts(scoped), "cities": cities, "no_city": no_city, "areas": areas,
                         "categories": categories})


class SuspendUserView(AdminAPIView):
    @extend_schema(tags=["admin"], request=SuspendUserSerializer, responses={200: AdminUserSerializer})
    def post(self, request, pk):
        user = get_object_or_404(User, pk=pk)
        serializer = SuspendUserSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = account_services.set_suspension(user, request.user, True, serializer.validated_data["reason"], request)
        return Response(AdminUserSerializer(user).data)


class ReactivateUserView(AdminAPIView):
    @extend_schema(tags=["admin"], request=None, responses={200: AdminUserSerializer})
    def post(self, request, pk):
        user = get_object_or_404(User, pk=pk)
        user = account_services.set_suspension(user, request.user, False, "", request)
        return Response(AdminUserSerializer(user).data)


@extend_schema(tags=["admin"], parameters=DATE_PARAMS)
class AdminRequestsView(generics.ListAPIView):
    permission_classes = [IsPlatformAdmin]
    serializer_class = ServiceRequestSerializer
    filterset_fields = ["status", "category", "city"]

    def get_queryset(self):
        return (
            ServiceRequest.objects.filter(_date_filter(self.request))
            .select_related("category", "customer", "city").prefetch_related("images")
        )


@extend_schema(tags=["admin"], parameters=DATE_PARAMS)
class AdminBookingsView(generics.ListAPIView):
    permission_classes = [IsPlatformAdmin]
    serializer_class = BookingSerializer
    filterset_fields = {"status": ["exact"], "worker": ["exact"], "request__city": ["exact"]}
    ordering_fields = ["created_at", "agreed_price"]

    def get_queryset(self):
        return (
            Booking.objects.filter(_date_filter(self.request))
            .select_related("request__category", "customer", "worker__user", "commission", "review")
            .prefetch_related("status_logs", "worker__services__category")
        )


class RevenueView(AdminAPIView):
    @extend_schema(tags=["admin"], parameters=DATE_PARAMS, responses={200: dict})
    def get(self, request):
        qs = Commission.objects.filter(_date_filter(request))
        totals = qs.aggregate(
            bookings=Count("id"), gross=Sum("gross_amount"), commission=Sum("commission_amount"),
            worker_earnings=Sum("worker_earning"),
            collected=Sum("commission_amount", filter=Q(status=Commission.Status.COLLECTED)),
            pending=Sum("commission_amount", filter=Q(status=Commission.Status.PENDING)),
        )
        monthly = (
            qs.annotate(month=TruncMonth("created_at")).values("month")
            .annotate(bookings=Count("id"), gross=Sum("gross_amount"), commission=Sum("commission_amount"))
            .order_by("month")
        )
        payments = Payment.objects.filter(_date_filter(request), status=Payment.Status.COMPLETED)
        return Response({
            "completed_bookings": totals["bookings"],
            "gross_booking_value": money(totals["gross"]),
            "commission_revenue": money(totals["commission"]),
            "worker_earnings": money(totals["worker_earnings"]),
            "commission_collected": money(totals["collected"]),
            "commission_pending": money(totals["pending"]),
            "payments_received": money(payments.aggregate(s=Sum("amount"))["s"]),
            "refunds_paid": money(Refund.objects.filter(_date_filter(request)).aggregate(s=Sum("amount"))["s"]),
            "payments_by_method": {
                r["method"]: money(r["s"]) for r in payments.values("method").annotate(s=Sum("amount")).order_by("method")
            },
            "monthly": [
                {"month": r["month"].date().isoformat(), "bookings": r["bookings"], "gross": money(r["gross"]),
                 "commission": money(r["commission"])}
                for r in monthly
            ],
        })


@extend_schema(tags=["admin"], parameters=DATE_PARAMS)
class CommissionsView(generics.ListAPIView):
    permission_classes = [IsPlatformAdmin]
    serializer_class = CommissionSerializer
    filterset_fields = ["status", "worker"]

    def get_queryset(self):
        return Commission.objects.filter(_date_filter(self.request)).select_related("worker__user")


class CommissionSettingsView(AdminAPIView):
    @extend_schema(tags=["admin"], responses={200: PlatformSettingsSerializer})
    def get(self, request):
        return Response(PlatformSettingsSerializer(PlatformSettings.load()).data)

    @extend_schema(tags=["admin"], request=PlatformSettingsSerializer, responses={200: PlatformSettingsSerializer})
    def patch(self, request):
        settings_obj = PlatformSettings.load()
        before = PlatformSettingsSerializer(settings_obj).data
        serializer = PlatformSettingsSerializer(settings_obj, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save(updated_by=request.user)
        after = PlatformSettingsSerializer(settings_obj).data
        changes = {k: {"old": before[k], "new": after[k]} for k in after if k != "updated_at" and before[k] != after[k]}
        action_type = (AuditLog.Action.COMMISSION_CHANGED if set(changes) == {"commission_percent"}
                       else AuditLog.Action.SETTINGS_CHANGED)
        audit(request.user, action_type, settings_obj, request, changes=changes,
              old=before["commission_percent"], new=after["commission_percent"])
        return Response(PlatformSettingsSerializer(settings_obj).data)


class ReportsView(AdminAPIView):
    @extend_schema(tags=["admin"], parameters=DATE_PARAMS, responses={200: dict})
    def get(self, request):
        date_q = _date_filter(request)
        bookings = Booking.objects.filter(date_q)
        requests_qs = ServiceRequest.objects.filter(date_q)
        since = timezone.now() - timedelta(days=30)
        by_category = (
            bookings.values("request__category__name")
            .annotate(bookings=Count("id"), completed=Count("id", filter=Q(status=Booking.Status.COMPLETED)),
                      avg_price=Avg("agreed_price"))
            .order_by("-bookings")
        )
        top_workers = (
            WorkerProfile.objects.filter(verification_status="verified")
            .order_by("-completed_jobs_count", "-average_rating")
            .select_related("user")[:10]
        )
        by_city = (
            bookings.values("request__city__name")
            .annotate(bookings=Count("id"), completed=Count("id", filter=Q(status=Booking.Status.COMPLETED)))
            .order_by("-bookings")
        )
        daily = (
            Booking.objects.filter(created_at__gte=since).annotate(day=TruncDate("created_at"))
            .values("day").annotate(n=Count("id")).order_by("day")
        )
        total_requests = requests_qs.count()
        booked = requests_qs.filter(status=ServiceRequest.Status.BOOKED).count()
        return Response({
            "requests_by_status": _count_by(requests_qs, "status"),
            "bookings_by_status": _count_by(bookings, "status"),
            "request_to_booking_conversion": round(booked / total_requests, 4) if total_requests else 0,
            "bookings_by_category": [
                {"category": r["request__category__name"], "bookings": r["bookings"], "completed": r["completed"],
                 "avg_price": money(r["avg_price"]) if r["avg_price"] is not None else None}
                for r in by_category
            ],
            "bookings_by_city": [
                {"city": r["request__city__name"], "bookings": r["bookings"], "completed": r["completed"]}
                for r in by_city
            ],
            "top_workers": [
                {"id": w.pk, "name": w.user.record_name, "completed_jobs": w.completed_jobs_count,
                 "average_rating": str(w.average_rating)}
                for w in top_workers
            ],
            "daily_bookings_last_30_days": [{"date": r["day"].isoformat(), "bookings": r["n"]} for r in daily],
        })


class ProgressView(AdminAPIView):
    @extend_schema(
        tags=["admin"], parameters=[OpenApiParameter("period", str, enum=list(PERIODS))], responses={200: dict},
        summary="Jobs, bookings, commission and sign-ups over time, with totals against the period before.",
    )
    def get(self, request):
        period = request.query_params.get("period", "30d")
        if period not in PERIODS:
            raise ValidationError({"period": f"Choose one of: {', '.join(PERIODS)}."})
        return Response(progress(period))


@extend_schema(tags=["admin"])
class AuditLogView(generics.ListAPIView):
    permission_classes = [IsPlatformAdmin]
    serializer_class = AuditLogSerializer
    filterset_fields = ["action", "actor", "target_type"]
    queryset = AuditLog.objects.select_related("actor")


# ---------------------------------------------------------------------------
# Stage 2: plans, subscriptions, featured listings, complaints
# ---------------------------------------------------------------------------
class _AuditedPlanViewSet(viewsets.ModelViewSet):
    permission_classes = [IsPlatformAdmin]
    http_method_names = ["get", "post", "patch"]
    pagination_class = None

    def perform_create(self, serializer):
        obj = serializer.save()
        audit(self.request.user, AuditLog.Action.PLAN_CHANGED, obj, self.request, op="create")

    def perform_update(self, serializer):
        obj = serializer.save()
        audit(self.request.user, AuditLog.Action.PLAN_CHANGED, obj, self.request, op="update",
              changes={k: str(v) for k, v in serializer.validated_data.items()})


@extend_schema(tags=["admin"])
class AdminSubscriptionPlanViewSet(_AuditedPlanViewSet):
    serializer_class = SubscriptionPlanSerializer
    queryset = SubscriptionPlan.objects.all()


@extend_schema(tags=["admin"])
class AdminFeaturedPlanViewSet(_AuditedPlanViewSet):
    serializer_class = FeaturedPlanSerializer
    queryset = FeaturedPlan.objects.all()


@extend_schema(tags=["admin"])
class AdminSubscriptionViewSet(viewsets.ReadOnlyModelViewSet):
    permission_classes = [IsPlatformAdmin]
    serializer_class = WorkerSubscriptionSerializer
    filterset_fields = ["status", "worker", "plan"]
    queryset = WorkerSubscription.objects.select_related("plan", "payment", "worker__user")

    @extend_schema(tags=["admin"], request=None, responses={200: WorkerSubscriptionSerializer},
                   summary="Activate a pending subscription manually (e.g. paid by bank transfer). Audited.")
    @action(detail=True, methods=["post"])
    def activate(self, request, pk=None):
        subscription = billing_services.admin_activate_subscription(self.get_object(), request.user, request)
        return Response(WorkerSubscriptionSerializer(subscription).data)


@extend_schema(tags=["admin"])
class AdminFeaturedListingViewSet(viewsets.ReadOnlyModelViewSet):
    permission_classes = [IsPlatformAdmin]
    serializer_class = FeaturedListingSerializer
    filterset_fields = ["status", "worker", "category"]
    queryset = FeaturedListing.objects.select_related("plan", "category", "payment", "worker__user")

    @extend_schema(tags=["admin"], request=SuspendUserSerializer, responses={200: FeaturedListingSerializer},
                   summary="Cancel a featured listing (e.g. policy violation). Audited.")
    @action(detail=True, methods=["post"])
    def cancel(self, request, pk=None):
        listing = self.get_object()
        serializer = SuspendUserSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        if listing.status not in (FeaturedListing.Status.ACTIVE, FeaturedListing.Status.PENDING_PAYMENT):
            return Response({"detail": f"Listing is already {listing.status}."}, status=status.HTTP_409_CONFLICT)
        listing.status = FeaturedListing.Status.CANCELLED
        listing.save(update_fields=["status", "updated_at"])
        audit(request.user, AuditLog.Action.FEATURED_CANCELLED, listing, request,
              reason=serializer.validated_data["reason"])
        return Response(FeaturedListingSerializer(listing).data)


@extend_schema(tags=["admin"])
class AdminComplaintViewSet(viewsets.ReadOnlyModelViewSet):
    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminComplaintSerializer
    filterset_fields = ["status", "category", "booking", "raised_by", "against_user"]
    search_fields = ["subject", "description"]
    queryset = Complaint.objects.select_related("raised_by", "against_user", "booking", "held_commission")

    @extend_schema(tags=["admin"], request=ComplaintStatusSerializer, responses={200: AdminComplaintSerializer},
                   summary="Move a complaint to in_review, resolved or rejected. Audited; the reporter is notified.")
    @action(detail=True, methods=["post"], url_path="status")
    def set_status(self, request, pk=None):
        serializer = ComplaintStatusSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        complaint = support_services.update_complaint_status(
            self.get_object(), request.user, serializer.validated_data["status"],
            serializer.validated_data["resolution"], request,
        )
        return Response(AdminComplaintSerializer(complaint).data)


class OtherRevenueView(AdminAPIView):
    @extend_schema(tags=["admin"], parameters=DATE_PARAMS, responses={200: dict},
                   summary="Revenue from subscriptions, featured listings, customer memberships and emergency fees "
                           "(completed payments).")
    def get(self, request):
        qs = LedgerEntry.objects.filter(_date_filter(request), payment__status=Payment.Status.COMPLETED)
        sums = {r["entry_type"]: r["s"] for r in qs.values("entry_type").annotate(s=Sum("amount"))}
        now = _tz.now()
        return Response({
            "subscription_revenue": money(sums.get(LedgerEntry.EntryType.SUBSCRIPTION_REVENUE)),
            "featured_revenue": money(sums.get(LedgerEntry.EntryType.FEATURED_REVENUE)),
            "emergency_fee_revenue": money(sums.get(LedgerEntry.EntryType.EMERGENCY_FEE)),
            "membership_revenue": money(sums.get(LedgerEntry.EntryType.MEMBERSHIP_REVENUE)),
            "active_memberships": CustomerMembership.objects.filter(status="active", ends_at__gt=now).count(),
            "active_subscriptions": _count_by(
                WorkerSubscription.objects.filter(status="active", ends_at__gt=now), "plan__slug"
            ),
            "active_featured_listings": FeaturedListing.objects.filter(status="active", ends_at__gt=now).count(),
            "open_complaints": Complaint.objects.filter(status__in=["open", "in_review"]).count(),
        })


@extend_schema(tags=["admin"])
class AdminSettlementViewSet(viewsets.ReadOnlyModelViewSet):
    """Worker payouts and commission payments. Open payout requests: `?kind=payout&status=requested`."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = SettlementSerializer
    filterset_fields = ["kind", "status", "worker", "method"]
    queryset = WorkerSettlement.objects.select_related("worker__user").prefetch_related("commissions")

    @extend_schema(tags=["admin"], request=MarkPayoutPaidSerializer, responses={200: SettlementSerializer},
                   summary="After sending the money: mark a payout paid with the transfer reference. Audited.")
    @action(detail=True, methods=["post"], url_path="mark-paid")
    def mark_paid(self, request, pk=None):
        serializer = MarkPayoutPaidSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        settlement = wallet.mark_payout_paid(self.get_object(), request.user, serializer.validated_data["reference"])
        audit(request.user, AuditLog.Action.PAYOUT_PAID, settlement, request, amount=money(settlement.amount),
              worker_id=settlement.worker_id, reference=settlement.reference)
        return Response(SettlementSerializer(settlement).data)

    @extend_schema(tags=["admin"], request=RejectPayoutSerializer, responses={200: SettlementSerializer},
                   summary="Decline a payout request; the balance goes back to the worker's wallet. Audited.")
    @action(detail=True, methods=["post"])
    def reject(self, request, pk=None):
        serializer = RejectPayoutSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        settlement = wallet.reject_payout(self.get_object(), request.user, serializer.validated_data["reason"])
        audit(request.user, AuditLog.Action.PAYOUT_REJECTED, settlement, request, amount=money(settlement.amount),
              worker_id=settlement.worker_id, reason=settlement.note)
        return Response(SettlementSerializer(settlement).data)


@extend_schema(tags=["admin"])
class AdminPaymentViewSet(viewsets.ReadOnlyModelViewSet):
    """All payments. Disputed ones to resolve: `?status=disputed`. Refunded: `?refunded=true`."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminPaymentSerializer
    filterset_fields = ["status", "method", "purpose", "booking", "payer"]
    search_fields = ["reference", "gateway_transaction_id", "payer__full_name", "payer__phone",
                     "payer__deletion__full_name", "booking__worker__cnic_number",
                     "booking__worker__user__deletion__cnic_number"]

    def get_queryset(self):
        qs = Payment.objects.select_related("payer", "booking__worker__user").prefetch_related("refunds__created_by")
        refunded = self.request.query_params.get("refunded", "").lower()
        if refunded == "true":
            qs = qs.filter(refunded_amount__gt=0)
        return qs.order_by("-created_at")

    @extend_schema(tags=["admin"], parameters=[
        OpenApiParameter("refunded", bool, description="true: only payments with a refund")])
    def list(self, request, *args, **kwargs):
        return super().list(request, *args, **kwargs)

    @extend_schema(tags=["admin"], request=RefundRequestSerializer, responses={201: RefundSerializer},
                   summary="After sending money back: record a full or partial refund of a completed booking "
                           "payment, optionally charging the worker's share to their wallet. Audited.")
    @action(detail=True, methods=["post"])
    def refund(self, request, pk=None):
        serializer = RefundRequestSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        refund = refunds.refund_payment(self.get_object(), request.user, **serializer.validated_data)
        audit(request.user, AuditLog.Action.PAYMENT_REFUNDED, refund.payment, request, amount=money(refund.amount),
              worker_share=money(refund.worker_share), method=refund.method, reference=refund.reference,
              reason=refund.reason, complaint_id=refund.complaint_id)
        return Response(RefundSerializer(refund).data, status=status.HTTP_201_CREATED)

    @extend_schema(tags=["admin"], request=ResolvePaymentSerializer, responses={200: AdminPaymentSerializer},
                   summary="Resolve a disputed payment after checking the merchant portal: accept, refund or "
                           "reject. Audited.")
    @action(detail=True, methods=["post"])
    def resolve(self, request, pk=None):
        serializer = ResolvePaymentSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        payment, refund = refunds.resolve_disputed(self.get_object(), request.user, **serializer.validated_data)
        audit(request.user, AuditLog.Action.PAYMENT_RESOLVED, payment, request,
              resolution=serializer.validated_data["resolution"], note=serializer.validated_data["note"],
              amount=money(payment.amount), refund_id=refund.pk if refund else None,
              reference=refund.reference if refund else None)
        payment = self.get_queryset().get(pk=payment.pk)
        return Response(AdminPaymentSerializer(payment).data)


class WorkerBalancesView(AdminAPIView):
    @extend_schema(tags=["admin"], responses={200: WorkerBalanceSerializer(many=True)},
                   parameters=[OpenApiParameter("owing", bool, description="true: workers who owe commission; "
                                                "false: workers KaamNow owes")],
                   summary="Unsettled balance per worker, most owed commission first.")
    def get(self, request):
        owing = {"true": True, "false": False}.get(request.query_params.get("owing", "").lower())
        return Response(WorkerBalanceSerializer(wallet.balances(owing), many=True).data)


class RecordCommissionView(AdminAPIView):
    @extend_schema(tags=["admin"], request=RecordCommissionSerializer, responses={201: SettlementSerializer},
                   summary="Record that a worker paid the commission they owe in cash or by bank transfer. Audited.")
    def post(self, request, pk):
        worker = get_object_or_404(WorkerProfile, pk=pk)
        serializer = RecordCommissionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        settlement = wallet.record_commission_received(worker, request.user, **serializer.validated_data)
        audit(request.user, AuditLog.Action.COMMISSION_COLLECTED, settlement, request,
              amount=money(settlement.amount), worker_id=worker.pk, method=settlement.method,
              reference=settlement.reference)
        return Response(SettlementSerializer(settlement).data, status=status.HTTP_201_CREATED)
