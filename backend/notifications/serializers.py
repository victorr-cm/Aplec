from rest_framework import serializers

from .models import Notification, UserNotificationSetting


class NotificationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Notification
        fields = ["id", "type", "message", "is_read", "created_at"]
        read_only_fields = ["id", "type", "message", "created_at"]


class NotificationEsSerializer(serializers.ModelSerializer):
    """Serializer with Spanish field aliases for Flutter frontend (CAP-6)."""

    tipo = serializers.CharField(source="type", read_only=True)
    mensaje = serializers.CharField(source="message", read_only=True)
    leida = serializers.BooleanField(source="is_read")

    class Meta:
        model = Notification
        fields = ["id", "tipo", "mensaje", "leida", "created_at"]
        read_only_fields = ["id", "tipo", "mensaje", "created_at"]


class UserNotificationSettingSerializer(serializers.ModelSerializer):
    class Meta:
        model = UserNotificationSetting
        fields = ["solicitud", "recordatorio", "decision", "chat", "inactividad"]
