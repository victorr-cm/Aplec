from rest_framework import serializers

from .models import Notification, UserNotificationSetting


class NotificationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Notification
        fields = ["id", "type", "message", "is_read", "created_at"]
        read_only_fields = ["id", "type", "message", "created_at"]


class UserNotificationSettingSerializer(serializers.ModelSerializer):
    class Meta:
        model = UserNotificationSetting
        fields = ["solicitud", "recordatorio", "decision", "chat", "inactividad"]
