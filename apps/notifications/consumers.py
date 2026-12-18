from channels.generic.websocket import AsyncJsonWebsocketConsumer

from apps.common.realtime import user_group


class UserConsumer(AsyncJsonWebsocketConsumer):
    """ws/me/: the signed-in user's own live events (new notifications), so the app can alert
    and refresh at once even without Firebase push. Only ever the caller's own events."""

    async def connect(self):
        user = self.scope.get("user")
        if user is None or not user.is_authenticated:
            await self.close(code=4401)
            return
        self.group = user_group(user.pk)
        await self.channel_layer.group_add(self.group, self.channel_name)
        await self.accept()

    async def disconnect(self, code):
        if hasattr(self, "group"):
            await self.channel_layer.group_discard(self.group, self.channel_name)

    async def receive_json(self, content, **kwargs):
        if isinstance(content, dict) and content.get("type") == "ping":
            await self.send_json({"type": "pong"})

    async def user_event(self, event):
        await self.send_json({"type": event["event"], "data": event["data"]})
