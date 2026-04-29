from django.contrib.auth import get_user_model
from django.test import TestCase

from gamification.models import Badge, UserBadge

User = get_user_model()


class BadgeModelTest(TestCase):
    def setUp(self):
        self.badge = Badge.objects.create(
            name="Música Fan",
            description="Asiste a 3 eventos de música",
            category="musica",
            level="plata",
            required_events=3,
        )
        self.user = User.objects.create_user(email="test@user.com", password="password123")

    def test_badge_creation(self):
        self.assertEqual(self.badge.name, "Música Fan")
        self.assertEqual(str(self.badge), "Música Fan (Música - Plata)")

    def test_user_badge_creation(self):
        user_badge = UserBadge.objects.create(user=self.user, badge=self.badge)
        self.assertEqual(user_badge.user, self.user)
        self.assertEqual(user_badge.badge, self.badge)
        self.assertEqual(str(user_badge), f"{self.user.email} - {self.badge.name}")
        self.assertIsNotNone(user_badge.earned_at)
