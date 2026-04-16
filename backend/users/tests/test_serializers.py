from io import BytesIO

from PIL import Image

from django.test import TestCase

from rest_framework.test import APIRequestFactory

from events.models import Categoria
from users.models import User
from users.serializers import (
    AvatarSerializer,
    ChangePasswordSerializer,
    ProfileSerializer,
    RegisterSerializer,
    UserGustosSerializer,
)


def _make_image(fmt="JPEG", size=(100, 100), name="avatar.jpg"):
    """Genera un InMemoryUploadedFile con una imagen válida."""
    from django.core.files.uploadedfile import SimpleUploadedFile

    buf = BytesIO()
    Image.new("RGB", size).save(buf, format=fmt)
    buf.seek(0)
    content_type = {
        "JPEG": "image/jpeg",
        "PNG": "image/png",
        "WEBP": "image/webp",
    }[fmt]
    return SimpleUploadedFile(name, buf.read(), content_type=content_type)


class RegisterSerializerTest(TestCase):

    def test_valid_registration(self):
        data = {
            "email": "new@example.com",
            "username": "new_user",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        serializer = RegisterSerializer(data=data)
        self.assertTrue(serializer.is_valid(), serializer.errors)
        user = serializer.save()
        self.assertEqual(user.email, "new@example.com")
        self.assertEqual(user.username, "new_user")
        self.assertTrue(user.check_password("securepass123"))

    def test_duplicate_email(self):
        User.objects.create_user(email="dup@example.com", password="pass1234")
        data = {
            "email": "dup@example.com",
            "username": "unique_user",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("email", serializer.errors)

    def test_passwords_do_not_match(self):
        data = {
            "email": "new@example.com",
            "username": "test_user",
            "password": "securepass123",
            "password_confirm": "differentpass",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("password_confirm", serializer.errors)

    def test_password_too_short(self):
        data = {
            "email": "new@example.com",
            "username": "test_user",
            "password": "short",
            "password_confirm": "short",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("password", serializer.errors)

    def test_missing_email(self):
        data = {
            "username": "test_user",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("email", serializer.errors)

    def test_missing_username(self):
        data = {
            "email": "new@example.com",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("username", serializer.errors)

    def test_username_too_short(self):
        data = {
            "email": "new@example.com",
            "username": "ab",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("username", serializer.errors)

    def test_username_too_long(self):
        data = {
            "email": "new@example.com",
            "username": "a" * 21,
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("username", serializer.errors)

    def test_username_invalid_chars(self):
        data = {
            "email": "new@example.com",
            "username": "bad user!",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("username", serializer.errors)

    def test_username_duplicate(self):
        User.objects.create_user(
            email="first@example.com",
            password="pass1234",
            username="taken",
        )
        data = {
            "email": "new@example.com",
            "username": "taken",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        serializer = RegisterSerializer(data=data)
        self.assertFalse(serializer.is_valid())
        self.assertIn("username", serializer.errors)


class ProfileSerializerTest(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            email="profile@example.com",
            password="securepass123",
            username="TestUser",
        )

    def test_serializes_user_fields(self):
        serializer = ProfileSerializer(self.user)
        data = serializer.data
        self.assertEqual(data["email"], "profile@example.com")
        self.assertEqual(data["username"], "TestUser")
        self.assertIn("id", data)
        self.assertIn("created_at", data)

    def test_email_is_read_only(self):
        serializer = ProfileSerializer(
            self.user,
            data={"email": "hacked@example.com"},
            partial=True,
        )
        self.assertTrue(serializer.is_valid())
        serializer.save()
        self.user.refresh_from_db()
        self.assertEqual(self.user.email, "profile@example.com")

    def test_avatar_is_read_only(self):
        serializer = ProfileSerializer(
            self.user,
            data={"avatar": "http://evil.com/a.jpg"},
            partial=True,
        )
        self.assertTrue(serializer.is_valid())
        serializer.save()
        self.user.refresh_from_db()
        self.assertEqual(self.user.avatar, "")

    def test_update_username_and_bio(self):
        factory = APIRequestFactory()
        request = factory.patch("/fake/")
        request.user = self.user
        serializer = ProfileSerializer(
            self.user,
            data={"username": "Nuevo", "bio": "Mi bio"},
            partial=True,
            context={"request": request},
        )
        self.assertTrue(serializer.is_valid())
        serializer.save()
        self.user.refresh_from_db()
        self.assertEqual(self.user.username, "Nuevo")
        self.assertEqual(self.user.bio, "Mi bio")


class AvatarSerializerTest(TestCase):

    def test_valid_jpeg(self):
        img = _make_image("JPEG")
        serializer = AvatarSerializer(data={"avatar": img})
        self.assertTrue(serializer.is_valid())

    def test_valid_png(self):
        img = _make_image("PNG", name="avatar.png")
        serializer = AvatarSerializer(data={"avatar": img})
        self.assertTrue(serializer.is_valid())

    def test_valid_webp(self):
        img = _make_image("WEBP", name="avatar.webp")
        serializer = AvatarSerializer(data={"avatar": img})
        self.assertTrue(serializer.is_valid())

    def test_file_too_large(self):
        from django.core.files.uploadedfile import SimpleUploadedFile

        big_file = SimpleUploadedFile(
            "big.jpg",
            b"\x00" * (6 * 1024 * 1024),
            content_type="image/jpeg",
        )
        serializer = AvatarSerializer(data={"avatar": big_file})
        self.assertFalse(serializer.is_valid())
        self.assertIn("avatar", serializer.errors)

    def test_invalid_content_type(self):
        from django.core.files.uploadedfile import SimpleUploadedFile

        gif = SimpleUploadedFile("anim.gif", b"GIF89a", content_type="image/gif")
        serializer = AvatarSerializer(data={"avatar": gif})
        self.assertFalse(serializer.is_valid())
        self.assertIn("avatar", serializer.errors)


class ChangePasswordSerializerTest(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            email="pw@example.com",
            password="oldpass1234",
        )
        factory = APIRequestFactory()
        self.request = factory.post("/fake/")
        self.request.user = self.user

    def test_valid_change(self):
        data = {
            "old_password": "oldpass1234",
            "new_password": "newpass1234",
            "new_password_confirm": "newpass1234",
        }
        serializer = ChangePasswordSerializer(
            data=data,
            context={"request": self.request},
        )
        self.assertTrue(serializer.is_valid())

    def test_wrong_old_password(self):
        data = {
            "old_password": "wrongpass",
            "new_password": "newpass1234",
            "new_password_confirm": "newpass1234",
        }
        serializer = ChangePasswordSerializer(
            data=data,
            context={"request": self.request},
        )
        self.assertFalse(serializer.is_valid())
        self.assertIn("old_password", serializer.errors)

    def test_new_passwords_do_not_match(self):
        data = {
            "old_password": "oldpass1234",
            "new_password": "newpass1234",
            "new_password_confirm": "different1234",
        }
        serializer = ChangePasswordSerializer(
            data=data,
            context={"request": self.request},
        )
        self.assertFalse(serializer.is_valid())
        self.assertIn("new_password_confirm", serializer.errors)

    def test_new_password_too_short(self):
        data = {
            "old_password": "oldpass1234",
            "new_password": "short",
            "new_password_confirm": "short",
        }
        serializer = ChangePasswordSerializer(
            data=data,
            context={"request": self.request},
        )
        self.assertFalse(serializer.is_valid())
        self.assertIn("new_password", serializer.errors)


class UserGustosSerializerTests(TestCase):

    def setUp(self):
        self.cat1 = Categoria.objects.create(nombre="Deportes", activa=True)
        self.cat_inactiva = Categoria.objects.create(nombre="Clásica", activa=False)

    def test_valida_categorias_correctas(self):
        data = {"categoria": [self.cat1.id]}
        serializer = UserGustosSerializer(data=data)

        self.assertTrue(serializer.is_valid())
        self.assertEqual(len(serializer.validated_data["categoria"]), 1)

    def test_invalida_categoria_inexistente(self):
        data = {"categoria": [9999]}
        serializer = UserGustosSerializer(data=data)

        self.assertFalse(serializer.is_valid())
        self.assertIn("categoria", serializer.errors)

    def test_invalida_categoria_inactiva(self):
        data = {"categoria": [self.cat_inactiva.id]}
        serializer = UserGustosSerializer(data=data)

        self.assertFalse(serializer.is_valid())
        self.assertIn("categoria", serializer.errors)

    def test_valida_lista_vacia(self):
        data = {"categoria": []}
        serializer = UserGustosSerializer(data=data)

        self.assertTrue(serializer.is_valid())
        self.assertEqual(serializer.validated_data["categoria"], [])
