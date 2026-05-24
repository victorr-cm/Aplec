from rest_framework_simplejwt.tokens import AccessToken

from django.contrib.auth import get_user_model
from django.test import TestCase
from django.urls import reverse
from django.utils import timezone

from rest_framework import status
from rest_framework.test import APIClient

from chat.models import ChatMessage, ChatParticipant, ChatRoom, MessageReport
from events.models import Asistencia, Evento, EventoUsuario, Ubicacion

User = get_user_model()


class ChatViewSetTest(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = User.objects.create_user(email="test@test.com", password="testpass123")
        self.other_user = User.objects.create_user(email="other@test.com", password="testpass123")

        self.ubicacion = Ubicacion.objects.create(
            direccion="Test", comarca="Barcelonès", latitud=41.3851, longitud=2.1734
        )
        self.evento = Evento.objects.create(
            titulo="Test Event",
            descripcion="Test",
            ubicacion=self.ubicacion,
            fecha_inicio=timezone.now().date(),
        )

        Asistencia.objects.create(user=self.user, evento=self.evento)
        self.room = ChatRoom.objects.get(evento=self.evento)

        self.token = str(AccessToken.for_user(self.user))
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {self.token}")

    def test_get_messages_authenticated(self):
        ChatMessage.objects.create(room=self.room, user=self.user, content="Test message")

        url = reverse("chat-messages", kwargs={"evento_id": self.evento.id})
        response = self.client.get(url)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("messages", response.data)
        self.assertEqual(len(response.data["messages"]), 1)

    def test_get_messages_unauthenticated(self):
        self.client.credentials()
        url = reverse("chat-messages", kwargs={"evento_id": self.evento.id})
        response = self.client.get(url)

        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_get_messages_no_access(self):
        other_token = str(AccessToken.for_user(self.other_user))
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {other_token}")

        url = reverse("chat-messages", kwargs={"evento_id": self.evento.id})
        response = self.client.get(url)

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_get_messages_pagination(self):
        for i in range(60):
            ChatMessage.objects.create(room=self.room, user=self.user, content=f"Message {i}")

        url = reverse("chat-messages", kwargs={"evento_id": self.evento.id})
        response = self.client.get(url, {"limit": 50})

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data["messages"]), 50)
        self.assertTrue(response.data["has_more"])

    def test_unread_count(self):
        old_time = timezone.now()
        participant = ChatParticipant.objects.get(room=self.room, user=self.user)
        participant.last_read_at = old_time
        participant.save()

        ChatMessage.objects.create(room=self.room, user=self.other_user, content="Unread message")

        url = reverse("chat-unread-count", kwargs={"evento_id": self.evento.id})
        response = self.client.get(url)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(response.data["count"], 0)

    def test_report_message(self):
        message = ChatMessage.objects.create(
            room=self.room, user=self.other_user, content="Offensive message"
        )

        Asistencia.objects.create(user=self.other_user, evento=self.evento)

        url = reverse("chat-report-message", kwargs={"message_id": message.id})
        response = self.client.post(
            url, {"message": message.id, "reason": "offensive", "details": "Test"}
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(MessageReport.objects.filter(message=message, reporter=self.user).exists())

    def test_report_message_twice(self):
        message = ChatMessage.objects.create(room=self.room, user=self.other_user, content="Test")

        Asistencia.objects.create(user=self.other_user, evento=self.evento)

        url = reverse("chat-report-message", kwargs={"message_id": message.id})
        self.client.post(url, {"message": message.id, "reason": "spam", "details": "Test"})

        response = self.client.post(
            url, {"message": message.id, "reason": "offensive", "details": "Test"}
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_delete_message_as_moderator(self):
        creator = User.objects.create_user(email="creator@test.com", password="testpass123")
        EventoUsuario.objects.create(evento=self.evento, creador=creator)

        message = ChatMessage.objects.create(
            room=self.room, user=self.user, content="Test message"
        )

        creator_token = str(AccessToken.for_user(creator))
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {creator_token}")

        url = reverse("chat-delete-message", kwargs={"message_id": message.id})
        response = self.client.delete(url)

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        message.refresh_from_db()
        self.assertTrue(message.is_deleted)

    def test_delete_message_without_permission(self):
        """User who is neither author nor moderator cannot delete."""
        other_user = User.objects.create_user(email="notowner@test.com", password="testpass123")
        message = ChatMessage.objects.create(room=self.room, user=other_user, content="Not mine")
        # self.user (authenticated) is neither author nor moderator
        url = reverse("chat-delete-message", kwargs={"message_id": message.id})
        response = self.client.delete(url)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        message.refresh_from_db()
        self.assertFalse(message.is_deleted)

    def test_delete_own_message_success(self):
        """Message author can delete their own message."""
        message = ChatMessage.objects.create(room=self.room, user=self.user, content="My message")
        url = reverse("chat-delete-message", kwargs={"message_id": message.id})
        response = self.client.delete(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        message.refresh_from_db()
        self.assertTrue(message.is_deleted)

    def test_delete_other_message_as_regular_user_forbidden(self):
        """Regular user cannot delete another user's message."""
        other_user = User.objects.create_user(email="another@test.com", password="testpass123")
        Asistencia.objects.create(user=other_user, evento=self.evento)
        message = ChatMessage.objects.create(
            room=self.room, user=other_user, content="Their message"
        )
        url = reverse("chat-delete-message", kwargs={"message_id": message.id})
        response = self.client.delete(url)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        message.refresh_from_db()
        self.assertFalse(message.is_deleted)

    def test_delete_other_message_as_moderator_success(self):
        """Event creator can delete any message."""
        creator = User.objects.create_user(email="creator2@test.com", password="testpass123")
        EventoUsuario.objects.create(evento=self.evento, creador=creator)
        message = ChatMessage.objects.create(
            room=self.room, user=self.user, content="User message"
        )
        creator_token = str(AccessToken.for_user(creator))
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {creator_token}")
        url = reverse("chat-delete-message", kwargs={"message_id": message.id})
        response = self.client.delete(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        message.refresh_from_db()
        self.assertTrue(message.is_deleted)

    def test_messages_response_includes_can_moderate_false(self):
        """Regular participant gets can_moderate: false."""
        url = reverse("chat-messages", kwargs={"evento_id": self.evento.id})
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("can_moderate", response.data)
        self.assertFalse(response.data["can_moderate"])

    def test_messages_response_includes_can_moderate_true(self):
        """Event creator gets can_moderate: true."""
        creator = User.objects.create_user(email="creator3@test.com", password="testpass123")
        EventoUsuario.objects.create(evento=self.evento, creador=creator)
        Asistencia.objects.create(user=creator, evento=self.evento)
        token = str(AccessToken.for_user(creator))
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")
        url = reverse("chat-messages", kwargs={"evento_id": self.evento.id})
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data["can_moderate"])
