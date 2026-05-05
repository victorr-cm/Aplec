from rest_framework import serializers

from .models import Badge, UserBadge


class BadgeSerializer(serializers.ModelSerializer):
    class Meta:
        model = Badge
        fields = [
            "id",
            "name",
            "description",
            "category",
            "level",
            "required_events",
            "icon_url",
            "icon_locked_url",
        ]


class UserBadgeSerializer(serializers.ModelSerializer):
    badge = BadgeSerializer(read_only=True)

    class Meta:
        model = UserBadge
        fields = ["badge", "earned_at"]


class BadgeProgressSerializer(serializers.Serializer):
    id = serializers.IntegerField()
    name = serializers.CharField()
    description = serializers.CharField()
    level = serializers.CharField()
    icon_url = serializers.URLField(allow_null=True)
    icon_locked_url = serializers.URLField(allow_null=True)
    earned = serializers.BooleanField()
    earned_at = serializers.DateTimeField(allow_null=True)
    progress = serializers.DictField()  # {"current": X, "required": Y}
