from django.test import TestCase

from users.models import User


class UserManagerTest(TestCase):

    def test_create_user_with_email(self):
        user = User.objects.create_user(
            email="test@example.com",
            password="securepass123",
        )
        self.assertEqual(user.email, "test@example.com")
        self.assertTrue(user.check_password("securepass123"))
        self.assertTrue(user.is_active)
        self.assertFalse(user.is_staff)
        self.assertFalse(user.is_superuser)

    def test_create_user_normalizes_email(self):
        user = User.objects.create_user(
            email="Test@EXAMPLE.com",
            password="securepass123",
        )
        self.assertEqual(user.email, "Test@example.com")

    def test_create_user_without_email_raises(self):
        with self.assertRaises(ValueError):
            User.objects.create_user(email="", password="securepass123")

    def test_create_user_with_extra_fields(self):
        user = User.objects.create_user(
            email="extra@example.com",
            password="securepass123",
            username="Pepito",
            bio="Hola mundo",
        )
        self.assertEqual(user.username, "Pepito")
        self.assertEqual(user.bio, "Hola mundo")

    def test_create_superuser(self):
        admin = User.objects.create_superuser(
            email="admin@example.com",
            password="adminpass123",
        )
        self.assertTrue(admin.is_staff)
        self.assertTrue(admin.is_superuser)
        self.assertTrue(admin.is_active)

    def test_create_superuser_not_staff_raises(self):
        with self.assertRaises(ValueError):
            User.objects.create_superuser(
                email="admin@example.com",
                password="adminpass123",
                is_staff=False,
            )

    def test_create_superuser_not_superuser_raises(self):
        with self.assertRaises(ValueError):
            User.objects.create_superuser(
                email="admin@example.com",
                password="adminpass123",
                is_superuser=False,
            )


class UserModelTest(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            email="model@example.com",
            password="securepass123",
        )

    def test_str_returns_email(self):
        self.assertEqual(str(self.user), "model@example.com")

    def test_username_field_is_email(self):
        self.assertEqual(User.USERNAME_FIELD, "email")

    def test_required_fields_empty(self):
        self.assertEqual(User.REQUIRED_FIELDS, [])

    def test_default_values(self):
        self.assertEqual(self.user.username, "")
        self.assertEqual(self.user.bio, "")
        self.assertEqual(self.user.avatar, "")
        self.assertEqual(self.user.location_text, "")
        self.assertIsNone(self.user.location_lat)
        self.assertIsNone(self.user.location_lon)
        self.assertIsNone(self.user.birth_date)

    def test_db_table_name(self):
        self.assertEqual(User._meta.db_table, "user")

    def test_ordering(self):
        self.assertEqual(User._meta.ordering, ["-created_at"])

    def test_created_at_auto_set(self):
        self.assertIsNotNone(self.user.created_at)

    def test_updated_at_auto_set(self):
        self.assertIsNotNone(self.user.updated_at)

    def test_email_unique(self):
        with self.assertRaises(Exception):
            User.objects.create_user(
                email="model@example.com",
                password="otherpass123",
            )
