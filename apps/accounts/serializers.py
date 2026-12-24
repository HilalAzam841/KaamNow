from django.utils.translation import gettext as _
from django.contrib.auth import authenticate, password_validation
from django.core.exceptions import ValidationError as DjangoValidationError
from rest_framework import serializers
from rest_framework_simplejwt.tokens import RefreshToken

from apps.catalog.models import WorkerService
from apps.common.fields import UserNameField
from apps.common.images import clean_image
from apps.common.validators import normalize_cnic, normalize_pk_phone, validate_document_upload

from .models import User, WorkerDocument, WorkerProfile
from .services import cnic_taken


def tokens_for(user):
    refresh = RefreshToken.for_user(user)
    refresh["role"] = user.role
    return {"refresh": str(refresh), "access": str(refresh.access_token)}


class UserSerializer(serializers.ModelSerializer):
    """The authenticated user's own account (includes private fields)."""

    worker_profile_id = serializers.SerializerMethodField()
    phone_verified = serializers.BooleanField(read_only=True)

    class Meta:
        model = User
        fields = [
            "id", "phone", "phone_verified", "email", "full_name", "role", "avatar", "default_address", "language",
            "booking_reminders", "worker_profile_id", "date_joined",
        ]
        read_only_fields = ["id", "phone", "phone_verified", "role", "date_joined", "worker_profile_id"]

    def get_worker_profile_id(self, obj) -> int | None:
        profile = getattr(obj, "worker_profile", None)
        return profile.pk if profile else None

    def to_representation(self, instance):
        data = super().to_representation(instance)
        # A worker without an account photo shows their worker profile picture in the app's header.
        if not data.get("avatar"):
            profile = getattr(instance, "worker_profile", None)
            picture = getattr(profile, "profile_picture", None) if profile else None
            if picture:
                request = self.context.get("request")
                data["avatar"] = request.build_absolute_uri(picture.url) if request else picture.url
        return data

    def validate_avatar(self, value):
        return clean_image(value) if value else value

    def validate_email(self, value):
        if not value:
            return None
        value = value.lower()
        if User.objects.filter(email__iexact=value).exclude(pk=self.instance.pk if self.instance else None).exists():
            raise serializers.ValidationError(_("This email is already in use."))
        return value


class RegisterSerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=20)
    password = serializers.CharField(write_only=True, min_length=8, style={"input_type": "password"})
    full_name = serializers.CharField(max_length=150)
    email = serializers.EmailField(required=False, allow_blank=True, allow_null=True)
    role = serializers.ChoiceField(choices=[User.Role.CUSTOMER, User.Role.WORKER], default=User.Role.CUSTOMER)
    cnic_number = serializers.CharField(required=False, allow_blank=True, max_length=15)
    referral_code = serializers.CharField(required=False, allow_blank=True, max_length=12,
                                          help_text="Invite code from a friend (new customers get welcome credit).")

    def validate_referral_code(self, value):
        from apps.promotions.models import ReferralCode

        value = (value or "").strip().upper()
        if value and not ReferralCode.objects.filter(code=value).exists():
            raise serializers.ValidationError(_("This invite code does not exist."))
        return value

    def validate_phone(self, value):
        try:
            phone = normalize_pk_phone(value)
        except DjangoValidationError as exc:
            raise serializers.ValidationError(exc.messages)
        if User.objects.filter(phone=phone).exists():
            raise serializers.ValidationError(_("An account with this phone number already exists."))
        return phone

    def validate_email(self, value):
        if not value:
            return None
        value = value.lower()
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError(_("An account with this email already exists."))
        return value

    def validate_full_name(self, value):
        value = value.strip()
        if len(value) < 2:
            raise serializers.ValidationError(_("Enter your full name."))
        return value

    def validate(self, attrs):
        if attrs["role"] == User.Role.WORKER:
            cnic = attrs.get("cnic_number")
            if not cnic:
                raise serializers.ValidationError({"cnic_number": _("CNIC number is required for service providers.")})
            try:
                attrs["cnic_number"] = normalize_cnic(cnic)
            except DjangoValidationError as exc:
                raise serializers.ValidationError({"cnic_number": exc.messages})
            if cnic_taken(attrs["cnic_number"]):
                raise serializers.ValidationError({"cnic_number": _("This CNIC is already registered.")})
        else:
            attrs.pop("cnic_number", None)
        candidate = User(phone=attrs["phone"], full_name=attrs["full_name"], email=attrs.get("email"))
        try:
            password_validation.validate_password(attrs["password"], candidate)
        except DjangoValidationError as exc:
            raise serializers.ValidationError({"password": exc.messages})
        return attrs


class LoginSerializer(serializers.Serializer):
    phone = serializers.CharField()
    password = serializers.CharField(write_only=True, style={"input_type": "password"})

    def validate(self, attrs):
        try:
            phone = normalize_pk_phone(attrs["phone"])
        except DjangoValidationError:
            raise serializers.ValidationError(_("Invalid phone number or password."), code="invalid_credentials")
        user = authenticate(request=self.context.get("request"), phone=phone, password=attrs["password"])
        if user is None:
            raise serializers.ValidationError(_("Invalid phone number or password."), code="invalid_credentials")
        if user.is_suspended:
            raise serializers.ValidationError(_("This account is suspended. Contact support."), code="account_suspended")
        attrs["user"] = user
        return attrs


class LogoutSerializer(serializers.Serializer):
    refresh = serializers.CharField()


class PasswordResetRequestSerializer(serializers.Serializer):
    phone = serializers.CharField(required=False)
    email = serializers.EmailField(required=False)

    def validate(self, attrs):
        if not attrs.get("phone") and not attrs.get("email"):
            raise serializers.ValidationError(_("Provide your phone number or email."))
        return attrs


class PasswordResetConfirmSerializer(serializers.Serializer):
    uid = serializers.CharField()
    token = serializers.CharField()
    new_password = serializers.CharField(write_only=True, min_length=8)


class PhoneCodeSerializer(serializers.Serializer):
    code = serializers.RegexField(r"^\s*\d{4,8}\s*$", max_length=12)


class PasswordResetSmsConfirmSerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=20)
    code = serializers.RegexField(r"^\s*\d{4,8}\s*$", max_length=12)
    new_password = serializers.CharField(write_only=True, min_length=8)


class PasswordChangeSerializer(serializers.Serializer):
    current_password = serializers.CharField(write_only=True)
    new_password = serializers.CharField(write_only=True, min_length=8)


class DeleteAccountSerializer(serializers.Serializer):
    password = serializers.CharField(write_only=True, style={"input_type": "password"})


class DeleteAccountBlockerSerializer(serializers.Serializer):
    code = serializers.CharField()
    message = serializers.CharField(help_text="What to finish first, in the user's language.")


class DeleteAccountCheckSerializer(serializers.Serializer):
    can_delete = serializers.BooleanField()
    blockers = DeleteAccountBlockerSerializer(many=True)


class WorkerServiceInlineSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source="category.display_name", read_only=True)

    class Meta:
        model = WorkerService
        fields = ["id", "category", "category_name", "description", "starting_price", "is_active"]


class WorkerProfileSerializer(serializers.ModelSerializer):
    badges = serializers.ListField(child=serializers.CharField(), read_only=True)
    """The worker's own profile (private view)."""

    full_name = serializers.CharField(source="user.full_name", read_only=True)
    phone = serializers.CharField(source="user.phone", read_only=True)
    services = WorkerServiceInlineSerializer(many=True, read_only=True)
    documents_uploaded = serializers.SerializerMethodField()
    city_name = serializers.SerializerMethodField(help_text="The city the worker's base is in, or null.")
    skill_tests_missing = serializers.SerializerMethodField(
        help_text="Services the worker must still pass a skills test for before approval ({id, name}).")

    class Meta:
        model = WorkerProfile
        fields = [
            "id", "full_name", "phone", "cnic_number", "bio", "experience_years", "profile_picture",
            "base_latitude", "base_longitude", "city_name", "service_area", "service_radius_km", "is_available",
            "verification_status", "rejection_reason", "verified_at", "average_rating", "rating_count",
            "completed_jobs_count", "level", "badges", "services", "documents_uploaded", "skill_tests_missing",
            "created_at",
        ]
        read_only_fields = [
            "id", "is_available", "verification_status", "rejection_reason", "verified_at", "average_rating",
            "rating_count", "completed_jobs_count", "level", "badges", "created_at",
        ]
        extra_kwargs = {"cnic_number": {"allow_null": False}}  # only a deleted account has none

    def get_documents_uploaded(self, obj) -> list[str]:
        return sorted(set(obj.documents.values_list("document_type", flat=True)))

    def get_skill_tests_missing(self, obj) -> list[dict]:
        if obj.is_verified:
            return []
        from apps.skills.services import missing

        return [{"id": c.pk, "name": c.display_name} for c in missing(obj)]

    def get_city_name(self, obj) -> str | None:
        if obj.base_latitude is None or obj.base_longitude is None:
            return None
        from apps.cities.services import active_cities, city_for_point

        cache = self.context.setdefault("_active_cities", None)
        if cache is None:
            cache = self.context["_active_cities"] = active_cities()
        city = city_for_point(obj.base_latitude, obj.base_longitude, cache)
        return city.display_name if city else None

    def validate_profile_picture(self, value):
        return clean_image(value) if value else value

    def validate_cnic_number(self, value):
        try:
            value = normalize_cnic(value)
        except DjangoValidationError as exc:
            raise serializers.ValidationError(exc.messages)
        if self.instance and self.instance.is_verified and value != self.instance.cnic_number:
            raise serializers.ValidationError(_("CNIC cannot be changed after verification. Contact support."))
        if cnic_taken(value, exclude_worker=self.instance):
            raise serializers.ValidationError(_("This CNIC is already registered."))
        return value

    def validate(self, attrs):
        lat = attrs.get("base_latitude", getattr(self.instance, "base_latitude", None))
        lng = attrs.get("base_longitude", getattr(self.instance, "base_longitude", None))
        if (lat is None) != (lng is None):
            raise serializers.ValidationError(_("Provide both base_latitude and base_longitude."))
        if lat is not None and ("base_latitude" in attrs or "base_longitude" in attrs):
            from apps.cities.services import active_cities, city_for_point, served_names

            cities = active_cities()
            if cities and city_for_point(lat, lng, cities) is None:
                raise serializers.ValidationError({"base_latitude": _(
                    "KaamNow is not in this area yet. We work in: %(cities)s.") % {"cities": served_names(cities)}})
        return attrs

    def update(self, instance, validated_data):
        cnic_changed = "cnic_number" in validated_data and validated_data["cnic_number"] != instance.cnic_number
        instance = super().update(instance, validated_data)
        if cnic_changed and instance.verification_status == WorkerProfile.VerificationStatus.REJECTED:
            instance.verification_status = WorkerProfile.VerificationStatus.PENDING
            instance.save(update_fields=["verification_status", "updated_at"])
        return instance


class PublicWorkerSerializer(serializers.ModelSerializer):
    """Public worker card: no phone, CNIC, documents or exact home location."""

    full_name = UserNameField(source="user")
    is_verified = serializers.BooleanField(read_only=True)
    services = WorkerServiceInlineSerializer(many=True, read_only=True)
    plan_badge = serializers.SerializerMethodField()
    working_hours = serializers.SerializerMethodField()
    badges = serializers.ListField(child=serializers.CharField(), read_only=True)

    class Meta:
        model = WorkerProfile
        fields = [
            "id", "full_name", "profile_picture", "bio", "experience_years", "service_area", "is_verified",
            "average_rating", "rating_count", "completed_jobs_count", "level", "badges", "plan_badge", "services",
            "working_hours",
        ]
        read_only_fields = fields

    def get_working_hours(self, obj) -> list[dict]:
        """Weekly hours (empty when the worker has not set any: available any time)."""
        return [{"weekday": h.weekday, "start": h.start_time.strftime("%H:%M"), "end": h.end_time.strftime("%H:%M")}
                for h in obj.working_hours.all()]

    def get_plan_badge(self, obj) -> str:
        from apps.billing.services import current_plan

        plan = current_plan(obj)
        return plan.badge if plan else ""


class PublicWorkerDetailSerializer(PublicWorkerSerializer):
    is_favourite = serializers.SerializerMethodField()
    portfolio = serializers.SerializerMethodField()

    class Meta(PublicWorkerSerializer.Meta):
        fields = PublicWorkerSerializer.Meta.fields + ["is_favourite", "portfolio"]

    def get_portfolio(self, obj) -> list[dict]:
        """Photos of past work, in the worker's order. Hidden ones are left out."""
        from apps.portfolio.serializers import PortfolioPhotoSerializer
        from apps.portfolio.services import visible_photos

        return PortfolioPhotoSerializer(visible_photos(obj), many=True, context=self.context).data

    def get_is_favourite(self, obj) -> bool:
        """Whether the signed-in customer saved this worker."""
        return obj.pk in self.context.get("favourite_ids", set())


class NearbyWorkerSerializer(PublicWorkerSerializer):
    distance_km = serializers.FloatField(read_only=True)
    is_available = serializers.BooleanField(read_only=True)
    is_sponsored = serializers.BooleanField(
        read_only=True, default=False, help_text="Paid featured placement. The app must label it 'Sponsored'."
    )

    class Meta(PublicWorkerSerializer.Meta):
        fields = PublicWorkerSerializer.Meta.fields + ["distance_km", "is_available", "is_sponsored"]
        read_only_fields = fields


class AvailabilitySerializer(serializers.Serializer):
    is_available = serializers.BooleanField()


class WorkerDocumentSerializer(serializers.ModelSerializer):
    """Metadata only. The file itself is private and never returned as a URL."""

    file = serializers.FileField(write_only=True, validators=[validate_document_upload])

    class Meta:
        model = WorkerDocument
        fields = ["id", "document_type", "file", "original_filename", "status", "created_at"]
        read_only_fields = ["id", "original_filename", "status", "created_at"]


class AdminWorkerSerializer(WorkerProfileSerializer):
    full_name = serializers.CharField(source="user.record_name", read_only=True)
    phone = serializers.CharField(source="user.record_phone", read_only=True)
    cnic_number = serializers.CharField(source="record_cnic", read_only=True)
    account_deleted_at = serializers.DateTimeField(source="user.deleted_at", read_only=True, allow_null=True)
    email = serializers.CharField(source="user.email", read_only=True)
    documents = WorkerDocumentSerializer(many=True, read_only=True)
    user_id = serializers.IntegerField(source="user.id", read_only=True)
    skill_tests = serializers.SerializerMethodField(help_text="Each service's skills test and how the worker did.")

    class Meta(WorkerProfileSerializer.Meta):
        fields = WorkerProfileSerializer.Meta.fields + [
            "email", "documents", "user_id", "skill_tests", "account_deleted_at"]
        read_only_fields = fields

    def get_skill_tests(self, obj) -> list[dict]:
        from apps.skills.serializers import SkillTestRowSerializer
        from apps.skills.services import status

        return SkillTestRowSerializer(status(obj), many=True).data


class NearbyQuerySerializer(serializers.Serializer):
    category = serializers.IntegerField()
    latitude = serializers.DecimalField(max_digits=9, decimal_places=6, min_value=-90, max_value=90)
    longitude = serializers.DecimalField(max_digits=9, decimal_places=6, min_value=-180, max_value=180)
