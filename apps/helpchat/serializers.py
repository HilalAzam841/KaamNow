from rest_framework import serializers

from apps.common.fields import UserNameField

from .models import SupportConversation, SupportMessage


class SupportMessageSerializer(serializers.ModelSerializer):
    sender_name = serializers.SerializerMethodField()

    class Meta:
        model = SupportMessage
        fields = ["id", "from_staff", "sender_name", "body", "created_at"]
        read_only_fields = fields

    def get_sender_name(self, obj) -> str:
        # Users see "KaamNow support", never the admin's own name.
        if obj.from_staff:
            return "KaamNow support"
        return obj.sender.full_name if obj.sender else ""


class SupportMessageCreateSerializer(serializers.Serializer):
    body = serializers.CharField(max_length=2000)


class SupportConversationSerializer(serializers.ModelSerializer):
    class Meta:
        model = SupportConversation
        fields = ["id", "status", "last_message_at", "user_unread", "closed_at", "created_at"]
        read_only_fields = fields


class MySupportChatSerializer(serializers.Serializer):
    conversation = SupportConversationSerializer(allow_null=True)


class AdminSupportConversationSerializer(serializers.ModelSerializer):
    user_name = serializers.CharField(source="user.full_name", read_only=True)
    user_phone = serializers.CharField(source="user.phone", read_only=True)
    user_role = serializers.CharField(source="user.role", read_only=True)

    class Meta:
        model = SupportConversation
        fields = ["id", "user", "user_name", "user_phone", "user_role", "status", "last_message_at",
                  "last_message_preview", "admin_unread", "user_unread", "closed_at", "closed_by", "created_at"]
        read_only_fields = fields


class SupportRecentJobSerializer(serializers.Serializer):
    id = serializers.IntegerField()
    title = serializers.CharField(source="request.title")
    category = serializers.CharField(source="request.category.display_name")
    status = serializers.CharField()
    agreed_price = serializers.DecimalField(max_digits=10, decimal_places=2)
    customer_name = UserNameField(source="customer")
    worker_name = UserNameField(source="worker.user")
    created_at = serializers.DateTimeField()


class AdminSupportConversationDetailSerializer(AdminSupportConversationSerializer):
    recent_jobs = serializers.SerializerMethodField()

    class Meta(AdminSupportConversationSerializer.Meta):
        fields = AdminSupportConversationSerializer.Meta.fields + ["recent_jobs"]
        read_only_fields = fields

    def get_recent_jobs(self, obj) -> list[dict]:
        from .services import recent_jobs

        return SupportRecentJobSerializer(recent_jobs(obj.user), many=True).data
