import shutil
import tempfile
from io import BytesIO
from unittest.mock import patch

from PIL import Image
from rest_framework_simplejwt.tokens import RefreshToken

from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import override_settings
from django.urls import reverse

from rest_framework import status
from rest_framework.test import APITestCase

from events.models import Categoria
from users.models import PasswordResetToken, User
from users.password_reset import create_password_reset_token

MEDIA_ROOT_TESTS = tempfile.mkdtemp()


def _make_image(fmt="JPEG", name="avatar.jpg"):
    buf = BytesIO()
    Image.new("RGB", (100, 100)).save(buf, format=fmt)
    buf.seek(0)
    ct = {"JPEG": "image/jpeg", "PNG": "image/png", "WEBP": "image/webp"}[fmt]
    return SimpleUploadedFile(name, buf.read(), content_type=ct)


class _AuthMixin:
    """Helpers compartidos para tests que requieren autenticación JWT."""

    def _create_user(
        self,
        email="user@example.com",
        password="testpass1234",
        username=None,
    ):
        return User.objects.create_user(
            email=email,
            password=password,
            username=username,
        )

    def _auth(self, user):
        token = RefreshToken.for_user(user)
        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {token.access_token}",
        )
        return token


# ───────────────────────── Auth endpoints ─────────────────────────


class RegisterViewTest(APITestCase):
    URL = "/api/auth/register/"

    def test_register_success(self):
        data = {
            "email": "new@example.com",
            "username": "new_user",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_201_CREATED)
        self.assertEqual(resp.data["email"], "new@example.com")
        self.assertEqual(resp.data["username"], "new_user")
        self.assertIn("id", resp.data)
        self.assertTrue(User.objects.filter(email="new@example.com").exists())

    def test_register_duplicate_email(self):
        User.objects.create_user(email="dup@example.com", password="pass1234")
        data = {
            "email": "dup@example.com",
            "username": "unique_user",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_register_duplicate_username(self):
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
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_register_passwords_mismatch(self):
        data = {
            "email": "new@example.com",
            "username": "test_user",
            "password": "securepass123",
            "password_confirm": "otherpass123",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_register_password_too_short(self):
        data = {
            "email": "new@example.com",
            "username": "test_user",
            "password": "short",
            "password_confirm": "short",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_register_missing_fields(self):
        resp = self.client.post(self.URL, {})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_register_invalid_username_chars(self):
        data = {
            "email": "new@example.com",
            "username": "bad user!",
            "password": "securepass123",
            "password_confirm": "securepass123",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)


class LoginViewTest(_AuthMixin, APITestCase):
    URL = "/api/auth/login/"

    def setUp(self):
        self.user = self._create_user(
            email="user@example.com",
            password="testpass1234",
            username="testuser",
        )

    def test_login_success(self):
        resp = self.client.post(
            self.URL,
            {"email": "user@example.com", "password": "testpass1234"},
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertIn("access", resp.data)
        self.assertIn("refresh", resp.data)
        self.assertEqual(resp.data["user"]["email"], "user@example.com")

    def test_login_with_username_success(self):
        resp = self.client.post(
            self.URL,
            {"email": "testuser", "password": "testpass1234"},
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data["user"]["username"], "testuser")

    def test_login_with_username_wrong_password(self):
        resp = self.client.post(
            self.URL,
            {"email": "testuser", "password": "wrongpass"},
        )
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_login_nonexistent_username(self):
        resp = self.client.post(
            self.URL,
            {"email": "ghostuser", "password": "testpass1234"},
        )
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_login_wrong_password(self):
        resp = self.client.post(
            self.URL,
            {"email": "user@example.com", "password": "wrongpass"},
        )
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)
        self.assertEqual(resp.data["detail"], "Credenciales incorrectas.")

    def test_login_nonexistent_email(self):
        resp = self.client.post(
            self.URL,
            {"email": "ghost@example.com", "password": "testpass1234"},
        )
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_login_missing_fields(self):
        resp = self.client.post(self.URL, {})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_login_inactive_user_fails(self):
        self.user.is_active = False
        self.user.save(update_fields=["is_active"])
        resp = self.client.post(
            self.URL,
            {"email": "user@example.com", "password": "testpass1234"},
        )
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)


class LogoutViewTest(_AuthMixin, APITestCase):
    URL = "/api/auth/logout/"

    def setUp(self):
        self.user = self._create_user()
        self.token = self._auth(self.user)

    def test_logout_success(self):
        resp = self.client.post(self.URL, {"refresh": str(self.token)})
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data["detail"], "Sesión cerrada correctamente.")

    def test_logout_invalid_token(self):
        resp = self.client.post(self.URL, {"refresh": "invalid-token"})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_logout_missing_refresh(self):
        resp = self.client.post(self.URL, {})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_logout_unauthenticated(self):
        self.client.credentials()
        resp = self.client.post(self.URL, {"refresh": str(self.token)})
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)


class TokenRefreshViewTest(_AuthMixin, APITestCase):
    URL = "/api/auth/token/refresh/"

    def test_refresh_success(self):
        user = self._create_user()
        token = RefreshToken.for_user(user)
        resp = self.client.post(self.URL, {"refresh": str(token)})
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertIn("access", resp.data)

    def test_refresh_invalid_token(self):
        resp = self.client.post(self.URL, {"refresh": "bad-token"})
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)


class PasswordResetViewTest(_AuthMixin, APITestCase):
    REQUEST_URL = "/api/auth/password-reset/"
    CONFIRM_URL = "/api/auth/password-reset/confirm/"

    def setUp(self):
        self.user = self._create_user()

    @patch("users.views._send_password_reset_email_task")
    def test_request_reset_sends_email(self, mock_task):
        resp = self.client.post(
            self.REQUEST_URL,
            {"email": "user@example.com"},
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        mock_task.assert_called_once()
        user_id, code = mock_task.call_args[0]
        self.assertEqual(user_id, self.user.pk)
        self.assertEqual(len(code), 6)
        self.assertTrue(code.isdigit())
        self.assertEqual(
            PasswordResetToken.objects.filter(user=self.user, is_used=False).count(),
            1,
        )

    @patch("users.views._send_password_reset_email_task")
    def test_request_reset_unknown_email_same_response(self, mock_task):
        resp = self.client.post(
            self.REQUEST_URL,
            {"email": "unknown@example.com"},
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        mock_task.assert_not_called()

    @patch("users.views.send_password_reset_email", return_value=True)
    def test_confirm_reset_success(self, _mock_send):
        code = create_password_reset_token(self.user)
        resp = self.client.post(
            self.CONFIRM_URL,
            {
                "email": "user@example.com",
                "code": code,
                "new_password": "newpass12345",
                "new_password_confirm": "newpass12345",
            },
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.user.refresh_from_db()
        self.assertTrue(self.user.check_password("newpass12345"))

    def test_confirm_reset_invalid_code(self):
        create_password_reset_token(self.user)
        resp = self.client.post(
            self.CONFIRM_URL,
            {
                "email": "user@example.com",
                "code": "000000",
                "new_password": "newpass12345",
                "new_password_confirm": "newpass12345",
            },
        )
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    @patch("users.views.send_password_reset_email", return_value=True)
    def test_confirm_reset_code_with_leading_zero_padding(self, _mock_send):
        from datetime import timedelta

        from django.utils import timezone

        from users.models import PasswordResetToken
        from users.password_reset import _hash_code

        PasswordResetToken.objects.filter(user=self.user, is_used=False).update(
            is_used=True,
        )
        PasswordResetToken.objects.create(
            user=self.user,
            token_hash=_hash_code("012345"),
            expires_at=timezone.now() + timedelta(hours=1),
        )
        resp = self.client.post(
            self.CONFIRM_URL,
            {
                "email": "user@example.com",
                "code": "12345",
                "new_password": "newpass12345",
                "new_password_confirm": "newpass12345",
            },
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

    @patch("users.views.send_password_reset_email", return_value=True)
    def test_confirm_reset_password_mismatch(self, _mock_send):
        code = create_password_reset_token(self.user)
        resp = self.client.post(
            self.CONFIRM_URL,
            {
                "email": "user@example.com",
                "code": code,
                "new_password": "newpass12345",
                "new_password_confirm": "different123",
            },
        )
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)


# ───────────────────────── Profile endpoints ─────────────────────────


class ProfileViewTest(_AuthMixin, APITestCase):
    URL = "/api/perfil/me/"

    def setUp(self):
        self.user = self._create_user()
        self._auth(self.user)

    def test_get_profile(self):
        resp = self.client.get(self.URL)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data["email"], "user@example.com")
        self.assertIn("id", resp.data)
        self.assertIn("created_at", resp.data)

    def test_get_profile_unauthenticated(self):
        self.client.credentials()
        resp = self.client.get(self.URL)
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_patch_profile(self):
        resp = self.client.patch(
            self.URL,
            {"username": "Nuevo", "bio": "Hola"},
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data["username"], "Nuevo")
        self.assertEqual(resp.data["bio"], "Hola")

    def test_patch_cannot_change_email(self):
        self.client.patch(self.URL, {"email": "hacked@example.com"})
        self.user.refresh_from_db()
        self.assertEqual(self.user.email, "user@example.com")

    def test_patch_location_fields(self):
        resp = self.client.patch(
            self.URL,
            {
                "location_text": "Barcelona",
                "location_lat": "41.389000",
                "location_lon": "2.159000",
            },
        )
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data["location_text"], "Barcelona")


@override_settings(MEDIA_ROOT=MEDIA_ROOT_TESTS)
class AvatarUploadViewTest(_AuthMixin, APITestCase):
    URL = "/api/perfil/me/avatar/"

    def setUp(self):
        self.user = self._create_user()
        self._auth(self.user)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(MEDIA_ROOT_TESTS, ignore_errors=True)
        super().tearDownClass()

    def test_upload_avatar_jpeg(self):
        img = _make_image("JPEG")
        resp = self.client.post(self.URL, {"avatar": img}, format="multipart")
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertIn("avatar", resp.data)
        self.user.refresh_from_db()
        self.assertNotEqual(self.user.avatar, "")

    def test_upload_avatar_png(self):
        img = _make_image("PNG", name="avatar.png")
        resp = self.client.post(self.URL, {"avatar": img}, format="multipart")
        self.assertEqual(resp.status_code, status.HTTP_200_OK)

    def test_upload_too_large(self):
        big = SimpleUploadedFile(
            "big.jpg",
            b"\x00" * (6 * 1024 * 1024),
            content_type="image/jpeg",
        )
        resp = self.client.post(self.URL, {"avatar": big}, format="multipart")
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_upload_invalid_type(self):
        gif = SimpleUploadedFile("a.gif", b"GIF89a", content_type="image/gif")
        resp = self.client.post(self.URL, {"avatar": gif}, format="multipart")
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_upload_unauthenticated(self):
        self.client.credentials()
        img = _make_image("JPEG")
        resp = self.client.post(self.URL, {"avatar": img}, format="multipart")
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)


class ChangePasswordViewTest(_AuthMixin, APITestCase):
    URL = "/api/perfil/me/change-password/"

    def setUp(self):
        self.user = self._create_user()
        self._auth(self.user)

    def test_change_password_success(self):
        data = {
            "old_password": "testpass1234",
            "new_password": "newpass12345",
            "new_password_confirm": "newpass12345",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.user.refresh_from_db()
        self.assertTrue(self.user.check_password("newpass12345"))

    def test_change_password_wrong_old(self):
        data = {
            "old_password": "wrongpass",
            "new_password": "newpass12345",
            "new_password_confirm": "newpass12345",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_change_password_mismatch(self):
        data = {
            "old_password": "testpass1234",
            "new_password": "newpass12345",
            "new_password_confirm": "different123",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_change_password_unauthenticated(self):
        self.client.credentials()
        data = {
            "old_password": "testpass1234",
            "new_password": "newpass12345",
            "new_password_confirm": "newpass12345",
        }
        resp = self.client.post(self.URL, data)
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)


class DeleteAccountViewTest(_AuthMixin, APITestCase):
    URL = "/api/perfil/me/delete/"

    def setUp(self):
        self.user = self._create_user()
        self._auth(self.user)

    def test_delete_account_soft_delete(self):
        resp = self.client.delete(self.URL)
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data["detail"], "Cuenta desactivada.")
        self.user.refresh_from_db()
        self.assertFalse(self.user.is_active)

    def test_user_still_exists_in_db(self):
        self.client.delete(self.URL)
        self.assertTrue(User.objects.filter(email="user@example.com").exists())

    def test_delete_unauthenticated(self):
        self.client.credentials()
        resp = self.client.delete(self.URL)
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)


class UserGustosViewTests(_AuthMixin, APITestCase):
    def setUp(self):
        self.user = self._create_user()
        self._auth(self.user)
        self.url = reverse("user-gustos")

        self.cat1 = Categoria.objects.create(nombre="Música", activa=True)
        self.cat2 = Categoria.objects.create(nombre="Teatro", activa=True)
        self.cat_inactiva = Categoria.objects.create(nombre="Cine", activa=False)

    def test_get_gustos_vacios(self):
        resp = self.client.get(self.url)

        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertEqual(resp.data, [])

    def test_put_gustos_correctos(self):
        payload = {"categoria": [self.cat1.id, self.cat2.id]}
        resp = self.client.put(self.url, data=payload, format="json")

        self.assertEqual(resp.status_code, status.HTTP_200_OK)

        self.user.refresh_from_db()
        self.assertEqual(self.user.preferred_categories.count(), 2)

    def test_put_gustos_con_id_inexistente(self):
        payload = {"categoria": [9999]}

        resp = self.client.put(self.url, data=payload, format="json")

        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

        self.user.refresh_from_db()
        self.assertEqual(self.user.preferred_categories.count(), 0)

    def test_put_gustos_con_categoria_inactiva(self):
        payload = {"categoria": [self.cat_inactiva.id]}

        resp = self.client.put(self.url, data=payload, format="json")

        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

        self.user.refresh_from_db()
        self.assertEqual(self.user.preferred_categories.count(), 0)

    def test_url_protegida_sin_autenticacion(self):
        self.client.credentials()  # quitar autenticación

        resp_get = self.client.get(self.url)
        self.assertEqual(resp_get.status_code, status.HTTP_401_UNAUTHORIZED)

        resp_put = self.client.put(self.url, data={"categoria": [self.cat1.id]}, format="json")
        self.assertEqual(resp_put.status_code, status.HTTP_401_UNAUTHORIZED)


# ───────────────────────── Google Auth ─────────────────────────


class GoogleAuthViewTest(APITestCase):
    URL = "/api/auth/google/"

    @patch("users.views.google_id_token.verify_oauth2_token")
    def test_google_auth_new_user(self, mock_verify):
        mock_verify.return_value = {"email": "google@example.com"}
        resp = self.client.post(self.URL, {"id_token": "valid-token"})
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertIn("access", resp.data)
        self.assertIn("refresh", resp.data)
        self.assertEqual(resp.data["user"]["email"], "google@example.com")
        self.assertTrue(resp.data["is_new_user"])
        self.assertTrue(User.objects.filter(email="google@example.com").exists())

    @patch("users.views.google_id_token.verify_oauth2_token")
    def test_google_auth_existing_user(self, mock_verify):
        User.objects.create_user(email="google@example.com", password="pass1234")
        mock_verify.return_value = {"email": "google@example.com"}
        resp = self.client.post(self.URL, {"id_token": "valid-token"})
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertFalse(resp.data["is_new_user"])

    @patch("users.views.google_id_token.verify_oauth2_token")
    def test_google_auth_inactive_user(self, mock_verify):
        user = User.objects.create_user(email="inactive@example.com", password="p")
        user.is_active = False
        user.save(update_fields=["is_active"])
        mock_verify.return_value = {"email": "inactive@example.com"}
        resp = self.client.post(self.URL, {"id_token": "valid-token"})
        self.assertEqual(resp.status_code, status.HTTP_401_UNAUTHORIZED)

    @patch("users.views.google_id_token.verify_oauth2_token")
    def test_google_auth_invalid_token(self, mock_verify):
        mock_verify.side_effect = ValueError("Invalid token")
        resp = self.client.post(self.URL, {"id_token": "bad-token"})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    @patch("users.views.google_id_token.verify_oauth2_token")
    def test_google_auth_no_email_in_token(self, mock_verify):
        mock_verify.return_value = {"sub": "12345"}
        resp = self.client.post(self.URL, {"id_token": "valid-token"})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_google_auth_missing_id_token(self):
        resp = self.client.post(self.URL, {})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)


# ───────────────────────── Check Username ─────────────────────────


class CheckUsernameViewTest(APITestCase):
    URL = "/api/auth/check-username/"

    def test_available_username(self):
        resp = self.client.get(self.URL, {"username": "free_name"})
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertTrue(resp.data["available"])

    def test_taken_username(self):
        User.objects.create_user(
            email="u@example.com",
            password="pass1234",
            username="taken",
        )
        resp = self.client.get(self.URL, {"username": "taken"})
        self.assertEqual(resp.status_code, status.HTTP_200_OK)
        self.assertFalse(resp.data["available"])

    def test_missing_param(self):
        resp = self.client.get(self.URL)
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)

    def test_too_short(self):
        resp = self.client.get(self.URL, {"username": "ab"})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn("error", resp.data)

    def test_too_long(self):
        resp = self.client.get(self.URL, {"username": "a" * 61})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn("error", resp.data)

    def test_invalid_chars(self):
        resp = self.client.get(self.URL, {"username": "bad user!"})
        self.assertEqual(resp.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn("error", resp.data)
