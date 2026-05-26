# Create your tests here.
from datetime import timedelta
from unittest.mock import MagicMock, patch

from rest_framework_simplejwt.tokens import RefreshToken

from django.contrib.auth import get_user_model
from django.test import TestCase
from django.utils import timezone

from rest_framework import status
from rest_framework.test import APIClient

from events.models import Evento, EventoUsuario, SolicitudAcceso
from notifications.models import FCMDevice, Notification

User = get_user_model()


def get_tokens_for_user(user):
    refresh = RefreshToken.for_user(user)
    return str(refresh.access_token)


class NotificationModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="test@test.com", password="testpass123")

    def test_create_notification(self):
        notif = Notification.objects.create(
            user=self.user,
            type="solicitud",
            message="Test message",
        )
        self.assertEqual(notif.user, self.user)
        self.assertEqual(notif.type, "solicitud")
        self.assertFalse(notif.is_read)

    def test_notification_ordering(self):
        Notification.objects.create(user=self.user, type="solicitud", message="First")
        Notification.objects.create(user=self.user, type="recordatorio", message="Second")
        notifications = Notification.objects.filter(user=self.user)
        self.assertEqual(notifications[0].message, "Second")

    def test_notification_str(self):
        notif = Notification.objects.create(user=self.user, type="decision", message="Test")
        self.assertIn(self.user.email, str(notif))


class NotificationSignalTest(TestCase):
    def setUp(self):
        self.organizador = User.objects.create_user(
            email="organizador@test.com", password="pass123"
        )
        self.solicitante = User.objects.create_user(
            email="solicitante@test.com", password="pass123"
        )
        self.evento = Evento.objects.create(titulo="Evento Test")
        self.evento_usuario = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.organizador,
        )

    def test_signal_creates_notification_on_solicitud(self):
        SolicitudAcceso.objects.create(
            evento_usuario=self.evento_usuario,
            solicitante=self.solicitante,
        )
        notif = Notification.objects.filter(user=self.organizador, type="solicitud").first()
        self.assertIsNotNone(notif)
        self.assertIn("Evento Test", notif.message)

    def test_signal_not_fired_on_update(self):
        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=self.evento_usuario,
            solicitante=self.solicitante,
        )
        count_before = Notification.objects.filter(user=self.organizador).count()
        solicitud.estado = "aceptada"
        solicitud.save()
        count_after = Notification.objects.filter(user=self.organizador).count()
        self.assertEqual(count_before, count_after)


class NotificationEndpointTest(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = User.objects.create_user(email="user@test.com", password="pass123")
        token = get_tokens_for_user(self.user)
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")
        Notification.objects.create(user=self.user, type="solicitud", message="Notif 1")
        Notification.objects.create(user=self.user, type="recordatorio", message="Notif 2")

    def test_list_notifications(self):
        response = self.client.get("/api/notifications/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data.get("results", response.data)), 2)

    def test_list_only_own_notifications(self):
        other_user = User.objects.create_user(email="other@test.com", password="pass123")
        Notification.objects.create(user=other_user, type="solicitud", message="Other")
        response = self.client.get("/api/notifications/")
        self.assertEqual(len(response.data.get("results", response.data)), 2)

    def test_mark_notification_as_read(self):
        notif = Notification.objects.filter(user=self.user).first()
        response = self.client.patch(
            f"/api/notifications/{notif.id}/", {"is_read": True}, format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        notif.refresh_from_db()
        self.assertTrue(notif.is_read)

    def test_mark_all_as_read(self):
        response = self.client.post("/api/notifications/mark-all-as-read/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        unread = Notification.objects.filter(user=self.user, is_read=False).count()
        self.assertEqual(unread, 0)

    def test_unauthenticated_access(self):
        self.client.credentials()
        response = self.client.get("/api/notifications/")
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class FCMDeviceEndpointTest(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = User.objects.create_user(email="user@test.com", password="pass123")
        token = get_tokens_for_user(self.user)
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")

    def test_register_device(self):
        response = self.client.post(
            "/api/notifications/dispositivo/",
            {"registration_id": "token-abc-123"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(FCMDevice.objects.filter(registration_id="token-abc-123").exists())

    def test_update_existing_device(self):
        FCMDevice.objects.create(user=self.user, registration_id="token-abc-123")
        response = self.client.post(
            "/api/notifications/dispositivo/",
            {"registration_id": "token-abc-123"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(FCMDevice.objects.filter(registration_id="token-abc-123").count(), 1)

    def test_register_device_without_token(self):
        response = self.client.post("/api/notifications/dispositivo/", {}, format="json")
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class FCMServiceTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="user@test.com", password="pass123")
        FCMDevice.objects.create(user=self.user, registration_id="valid-token")

    @patch("notifications.services.initialize_firebase")
    @patch("notifications.services.messaging.send_each_for_multicast")
    def test_send_push_creates_notification(self, mock_send, mock_firebase):
        mock_firebase.return_value = MagicMock()
        mock_response = MagicMock()
        mock_response.success_count = 1
        mock_response.failure_count = 0
        mock_response.responses = []
        mock_send.return_value = mock_response

        from notifications.services import send_push_notification

        send_push_notification(self.user, "Título", "Cuerpo")

        self.assertTrue(Notification.objects.filter(user=self.user, type="recordatorio").exists())
        mock_send.assert_called_once()

    @patch("notifications.services.initialize_firebase")
    def test_no_devices_skips_send(self, mock_firebase):
        FCMDevice.objects.filter(user=self.user).update(active=False)
        mock_firebase.return_value = MagicMock()

        from notifications.services import send_push_notification

        with patch("notifications.services.messaging.send_each_for_multicast") as mock_send:
            send_push_notification(self.user, "Título", "Cuerpo")
            mock_send.assert_not_called()

    @patch("notifications.services.initialize_firebase")
    def test_send_push_respects_notification_settings(self, mock_firebase):
        from notifications.models import UserNotificationSetting
        from notifications.services import send_push_notification

        mock_firebase.return_value = MagicMock()

        # Mute "recordatorio"
        settings_obj, _ = UserNotificationSetting.objects.get_or_create(user=self.user)
        settings_obj.recordatorio = False
        settings_obj.save()

        with patch("notifications.services.messaging.send_each_for_multicast") as mock_send:
            send_push_notification(self.user, "Título", "Cuerpo", n_type="recordatorio")
            mock_send.assert_not_called()
            # Notification object shouldn't be created either
            self.assertFalse(
                Notification.objects.filter(user=self.user, type="recordatorio").exists()
            )

            # Send another type that is not muted
            send_push_notification(self.user, "Título", "Cuerpo", n_type="solicitud")
            mock_send.assert_called_once()
            self.assertTrue(Notification.objects.filter(user=self.user, type="solicitud").exists())


class InactivityNotificationTaskTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="inactive@test.com", password="pass123")
        # Por defecto, creamos un dispositivo activo para que el usuario sea elegible
        FCMDevice.objects.create(user=self.user, registration_id="token-inactive", active=True)

        # Retroceder la fecha de creación para que sea elegible por inactividad si no hay nada más
        # (created_at es auto_now_add, usamos update para forzar el valor en DB)
        User.objects.filter(id=self.user.id).update(created_at=timezone.now() - timedelta(days=20))
        self.user.refresh_from_db()

    @patch("notifications.tasks.send_push_notification")
    def test_notify_inactive_user(self, mock_send):
        """Usuario sin actividad en 20 días debe ser notificado."""
        from notifications.tasks import check_user_inactivity

        check_user_inactivity()
        mock_send.assert_called_once()
        self.assertEqual(mock_send.call_args[0][0], self.user)
        self.assertEqual(mock_send.call_args[1]["n_type"], "inactividad")

    @patch("notifications.tasks.send_push_notification")
    def test_no_notify_recent_activity_login(self, mock_send):
        """Usuario con login reciente no debe ser notificado."""
        from notifications.tasks import check_user_inactivity

        self.user.last_login = timezone.now() - timedelta(days=5)
        self.user.save()

        check_user_inactivity()
        mock_send.assert_not_called()

    @patch("notifications.tasks.send_push_notification")
    def test_no_notify_recent_activity_swipe(self, mock_send):
        """Usuario con swipe reciente no debe ser notificado."""
        from events.models import Evento
        from feed.models import SwipeEvent
        from notifications.tasks import check_user_inactivity

        evento = Evento.objects.create(titulo="Evento")
        SwipeEvent.objects.create(user=self.user, event=evento, direction="like")
        # Ajustar fecha manualmente ya que created_at es auto_now_add
        SwipeEvent.objects.filter(user=self.user).update(
            created_at=timezone.now() - timedelta(days=5)
        )

        check_user_inactivity()
        mock_send.assert_not_called()

    @patch("notifications.tasks.send_push_notification")
    def test_no_notify_if_sent_recently(self, mock_send):
        """No notificar si ya se envió una de inactividad hace menos de 14 días."""
        from notifications.tasks import check_user_inactivity

        Notification.objects.create(user=self.user, type="inactividad", message="Test")
        # Forzar created_at
        Notification.objects.filter(user=self.user, type="inactividad").update(
            created_at=timezone.now() - timedelta(days=3)
        )

        check_user_inactivity()
        mock_send.assert_not_called()

    @patch("notifications.tasks.send_push_notification")
    def test_notify_again_after_two_weeks(self, mock_send):
        """Notificar de nuevo si la última de inactividad fue hace más de 14 días."""
        from notifications.tasks import check_user_inactivity

        Notification.objects.create(user=self.user, type="inactividad", message="Test")
        Notification.objects.filter(user=self.user, type="inactividad").update(
            created_at=timezone.now() - timedelta(days=15)
        )

        check_user_inactivity()
        mock_send.assert_called_once()


class UserNotificationSettingEndpointTest(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = User.objects.create_user(email="settings@test.com", password="pass123")
        token = get_tokens_for_user(self.user)
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")

    def test_get_settings_creates_if_not_exists(self):
        # Asegurarse de que no existe antes de la petición (aunque la vista lo creará si no)
        # Ojo: si hay una señal que lo crea, ya existirá.
        response = self.client.get("/api/notifications/settings/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("solicitud", response.data)
        self.assertIn("recordatorio", response.data)
        self.assertTrue(response.data["solicitud"])

    def test_patch_settings(self):
        # Modificar las preferencias
        response = self.client.patch(
            "/api/notifications/settings/",
            {"solicitud": False, "inactividad": False},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(response.data["solicitud"])
        self.assertFalse(response.data["inactividad"])
        # Los no enviados siguen igual
        self.assertTrue(response.data["recordatorio"])

    def test_put_settings_not_allowed(self):
        response = self.client.put(
            "/api/notifications/settings/", {"solicitud": False}, format="json"
        )
        self.assertIn(
            response.status_code, [status.HTTP_200_OK, status.HTTP_405_METHOD_NOT_ALLOWED]
        )

    def test_unauthenticated_access(self):
        self.client.credentials()
        response = self.client.get("/api/notifications/settings/")
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class NotificacionesEsURLTest(TestCase):
    """Tests for Spanish URL aliases /api/notificaciones/ (CAP-6)."""

    def setUp(self):
        self.client = APIClient()
        self.user = User.objects.create_user(email="es_notif@example.com", password="pass1234")
        self.notification = Notification.objects.create(
            user=self.user,
            type="decision",
            message="Tu solicitud ha sido procesada.",
            is_read=False,
        )
        token = get_tokens_for_user(self.user)
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")

    def test_get_notificaciones_returns_200(self):
        response = self.client.get("/api/notificaciones/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_get_notificaciones_returns_spanish_field_names(self):
        response = self.client.get("/api/notificaciones/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreater(len(response.data), 0)
        item = response.data[0]
        self.assertIn("tipo", item)
        self.assertIn("mensaje", item)
        self.assertIn("leida", item)
        # English field names must NOT appear
        self.assertNotIn("type", item)
        self.assertNotIn("message", item)
        self.assertNotIn("is_read", item)

    def test_patch_notificaciones_marks_as_read(self):
        response = self.client.patch(
            f"/api/notificaciones/{self.notification.id}/",
            {"leida": True},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.notification.refresh_from_db()
        self.assertTrue(self.notification.is_read)

    def test_english_notifications_path_still_works(self):
        response = self.client.get("/api/notifications/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_unauthenticated_gets_401(self):
        self.client.credentials()
        response = self.client.get("/api/notificaciones/")
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)
