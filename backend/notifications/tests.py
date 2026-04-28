# Create your tests here.
from unittest.mock import MagicMock, patch

from rest_framework_simplejwt.tokens import RefreshToken

from django.contrib.auth import get_user_model
from django.test import TestCase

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
    @patch("notifications.services.messaging.send_multicast")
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

        with patch("notifications.services.messaging.send_multicast") as mock_send:
            send_push_notification(self.user, "Título", "Cuerpo")
            mock_send.assert_not_called()
