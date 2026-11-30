from django.shortcuts import get_object_or_404
from drf_spectacular.utils import extend_schema
from rest_framework import mixins, status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.common.permissions import IsCustomer, IsPlatformAdmin
from apps.dashboard.models import AuditLog
from apps.dashboard.services import audit
from apps.jobs.models import ServiceRequest
from apps.jobs.serializers import ServiceRequestSerializer

from . import services
from .models import BusinessAccount, BusinessAddress, BusinessInvoice, BusinessMember
from .serializers import (
    AddMemberSerializer,
    AddressSerializer,
    AdminBusinessSerializer,
    BusinessSerializer,
    InvoiceDetailSerializer,
    InvoiceSerializer,
    MakeInvoiceSerializer,
    MarkPaidSerializer,
    MemberSerializer,
)


def _out(member):
    return BusinessSerializer(member.business, context={"member": member}).data


class MyBusinessView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["business"], responses={200: BusinessSerializer},
                   summary="The business account you are part of (404 when none). Owners and managers also see "
                           "the people, and what the business owes.")
    def get(self, request):
        return Response(_out(services.require_member(request.user)))

    @extend_schema(tags=["business"], request=BusinessSerializer, responses={201: BusinessSerializer},
                   summary="Open a business account. You become its owner; KaamNow approves it before staff can book.")
    def post(self, request):
        s = BusinessSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        services.create(request.user, **s.validated_data)
        return Response(_out(services.membership(request.user)), status=status.HTTP_201_CREATED)

    @extend_schema(tags=["business"], request=BusinessSerializer, responses={200: BusinessSerializer},
                   summary="Owners and managers change the business details.")
    def patch(self, request):
        m = services.require_member(request.user, manage=True)
        s = BusinessSerializer(m.business, data=request.data, partial=True)
        s.is_valid(raise_exception=True)
        s.save()
        return Response(_out(services.membership(request.user)))


class MembersView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["business"], request=AddMemberSerializer, responses={201: MemberSerializer},
                   summary="Add someone by the phone number of their KaamNow customer account. Only the owner adds managers.")
    def post(self, request):
        s = AddMemberSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        member = services.add_member(request.user, s.validated_data["phone"], s.validated_data["role"])
        return Response(MemberSerializer(member).data, status=status.HTTP_201_CREATED)


class MemberView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["business"], responses={204: None}, summary="Remove someone from the business.")
    def delete(self, request, pk):
        services.remove_member(request.user, get_object_or_404(BusinessMember, pk=pk))
        return Response(status=status.HTTP_204_NO_CONTENT)


class LeaveView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["business"], request=None, responses={204: None}, summary="Leave the business (not the owner).")
    def post(self, request):
        services.leave(request.user)
        return Response(status=status.HTTP_204_NO_CONTENT)


class AddressesView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["business"], responses={200: AddressSerializer(many=True)},
                   summary="The business's branches and sites, for booking a job there.")
    def get(self, request):
        m = services.require_member(request.user)
        return Response(AddressSerializer(m.business.addresses.all(), many=True).data)

    @extend_schema(tags=["business"], request=AddressSerializer, responses={201: AddressSerializer},
                   summary="Owners and managers add an address.")
    def post(self, request):
        s = AddressSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        address = services.add_address(request.user, **s.validated_data)
        return Response(AddressSerializer(address).data, status=status.HTTP_201_CREATED)


class AddressView(APIView):
    permission_classes = [IsCustomer]

    def _get(self, request, pk):
        m = services.require_member(request.user, manage=True)
        return get_object_or_404(BusinessAddress, pk=pk, business=m.business)

    @extend_schema(tags=["business"], request=AddressSerializer, responses={200: AddressSerializer})
    def patch(self, request, pk):
        s = AddressSerializer(self._get(request, pk), data=request.data, partial=True)
        s.is_valid(raise_exception=True)
        return Response(AddressSerializer(s.save()).data)

    @extend_schema(tags=["business"], responses={204: None})
    def delete(self, request, pk):
        self._get(request, pk).delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class BusinessJobsView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["business"], responses={200: ServiceRequestSerializer(many=True)},
                   summary="Jobs booked for the business, newest first: every job for owners and managers, "
                           "your own for staff.")
    def get(self, request):
        m = services.require_member(request.user)
        qs = ServiceRequest.objects.filter(business=m.business).select_related("category", "customer", "city")
        if not m.can_manage:
            qs = qs.filter(customer=request.user)
        rows = qs.prefetch_related("images").order_by("-created_at")[:100]
        return Response(ServiceRequestSerializer(rows, many=True, context={"request": request}).data)


class InvoicesView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["business"], responses={200: InvoiceSerializer(many=True)},
                   summary="The business's monthly bills (owners and managers).")
    def get(self, request):
        m = services.require_member(request.user, manage=True)
        return Response(InvoiceSerializer(m.business.invoices.all(), many=True).data)


class InvoiceView(APIView):
    permission_classes = [IsCustomer]

    @extend_schema(tags=["business"], responses={200: InvoiceDetailSerializer},
                   summary="One bill with every job on it.")
    def get(self, request, pk):
        m = services.require_member(request.user, manage=True)
        return Response(InvoiceDetailSerializer(get_object_or_404(BusinessInvoice, pk=pk, business=m.business)).data)


# ---------------------------------------------------------------------------
# Admin
# ---------------------------------------------------------------------------
@extend_schema(tags=["admin"])
class AdminBusinessViewSet(mixins.ListModelMixin, mixins.RetrieveModelMixin, mixins.UpdateModelMixin,
                           viewsets.GenericViewSet):
    """Approve or suspend business accounts, switch on monthly billing, set the credit limit and make bills."""

    permission_classes = [IsPlatformAdmin]
    serializer_class = AdminBusinessSerializer
    http_method_names = ["get", "patch", "post"]
    filterset_fields = ["status", "monthly_billing"]
    search_fields = ["name", "owner__phone", "owner__full_name"]
    queryset = BusinessAccount.objects.select_related("owner")

    def perform_update(self, serializer):
        business = serializer.instance
        data = dict(serializer.validated_data)
        new_status = data.pop("status", None)
        note = data.pop("admin_note", business.admin_note)
        for key, value in data.items():
            setattr(business, key, value)
        business.save()
        if new_status and new_status != business.status:
            services.set_status(business, self.request.user, new_status, note)
        elif note != business.admin_note:
            business.admin_note = note
            business.save(update_fields=["admin_note", "updated_at"])
        audit(self.request.user, AuditLog.Action.BUSINESS_CHANGED, business, self.request,
              changes={k: str(v) for k, v in serializer.validated_data.items()})

    @extend_schema(request=MakeInvoiceSerializer, responses={201: InvoiceDetailSerializer},
                   summary="Make a bill with every job put on the account and not billed yet.")
    @action(detail=True, methods=["post"])
    def invoice(self, request, pk=None):
        s = MakeInvoiceSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        invoice = services.make_invoice(self.get_object(), request.user, s.validated_data.get("period_end"))
        audit(request.user, AuditLog.Action.BUSINESS_CHANGED, invoice.business, request, invoice=invoice.number,
              amount=str(invoice.amount))
        return Response(InvoiceDetailSerializer(invoice).data, status=status.HTTP_201_CREATED)


@extend_schema(tags=["admin"])
class AdminBusinessInvoiceViewSet(mixins.ListModelMixin, mixins.RetrieveModelMixin, viewsets.GenericViewSet):
    permission_classes = [IsPlatformAdmin]
    filterset_fields = ["business", "status"]
    queryset = BusinessInvoice.objects.select_related("business")

    def get_serializer_class(self):
        return InvoiceDetailSerializer if self.action == "retrieve" else InvoiceSerializer

    @extend_schema(request=MarkPaidSerializer, responses={200: InvoiceSerializer},
                   summary="Record that the business paid this bill (bank transfer or cheque reference).")
    @action(detail=True, methods=["post"], url_path="mark-paid")
    def mark_paid(self, request, pk=None):
        s = MarkPaidSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        invoice = services.mark_paid(self.get_object(), request.user, s.validated_data["reference"])
        audit(request.user, AuditLog.Action.BUSINESS_CHANGED, invoice.business, request, invoice=invoice.number,
              paid=invoice.paid_reference)
        return Response(InvoiceSerializer(invoice).data)
