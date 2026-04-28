from django.test import TestCase

from gamification.models import Badge
from gamification.serializers import BadgeSerializer


class BadgeSerializerTest(TestCase):
    def setUp(self):
        self.badge = Badge.objects.create(
            name="Test Badge",
            description="Test Description",
            category="otros",
            level="bronce",
            required_events=5,
            icon_url="http://example.com/icon.png",
        )

    def test_badge_serializer(self):
        serializer = BadgeSerializer(self.badge)
        data = serializer.data
        self.assertEqual(data["name"], "Test Badge")
        self.assertEqual(data["category"], "otros")
        self.assertEqual(data["icon_url"], "http://example.com/icon.png")
