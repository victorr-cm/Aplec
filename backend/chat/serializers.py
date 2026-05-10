from rest_framework import serializers

from .models import ChatMessage, ChatRoom, MessageReport


class ChatMessageSerializer(serializers.ModelSerializer):
    user_username = serializers.CharField(source="user.username", read_only=True)
    user_avatar = serializers.ImageField(source="user.avatar", read_only=True)

    class Meta:
        model = ChatMessage
        fields = [
            "id",
            "user",
            "user_username",
            "user_avatar",
            "content",
            "created_at",
            "is_deleted",
        ]
        read_only_fields = ["id", "user", "created_at", "is_deleted"]


class MessageReportSerializer(serializers.ModelSerializer):
    class Meta:
        model = MessageReport
        fields = ["message", "reason", "details"]


class ChatRoomSerializer(serializers.ModelSerializer):
    class Meta:
        model = ChatRoom
        fields = ["evento", "created_at", "is_active", "readonly_after"]
        read_only_fields = fields
