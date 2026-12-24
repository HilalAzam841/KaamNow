from rest_framework import serializers

from .permissions import IsPlatformAdmin


class UserNameField(serializers.CharField):
    """A person's name. After they delete their account other users get "Deleted user", while KaamNow
    staff still see the name kept for the payment records. Point `source` at the user."""

    def __init__(self, **kwargs):
        kwargs["read_only"] = True
        super().__init__(**kwargs)

    def to_representation(self, user):
        request = self.context.get("request")
        staff = request is not None and IsPlatformAdmin().has_permission(request, None)
        return user.record_name if staff else user.full_name
