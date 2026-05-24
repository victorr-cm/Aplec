from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.test import TestCase
from django.utils import timezone

from chat.models import ChatMessage, ChatParticipant, ChatRoom
from chat.tasks import send_chat_message_notification
from events.models import Asistencia, Evento, Ubicacion

User = get_user_model()


class TasksTest(TestCase):
    def setUp(self):
        self.sender = User.objects.create_user(email="sender@test.com", password="testpass123")
        self.recipient = User.objects.create_user(
            email="recipient@test.com", password="testpass123"
        )

        self.ubicacion = Ubicacion.objects.create(
            direccion="Test", comarca="Barcelonès", latitud=41.3851, longitud=2.1734
        )
        self.evento = Evento.objects.create(
            titulo="Test Event",
            descripcion="Test",
            ubicacion=self.ubicacion,
            fecha_inicio=timezone.now().date(),
        )

        Asistencia.objects.create(user=self.sender, evento=self.evento)
        Asistencia.objects.create(user=self.recipient, evento=self.evento)

        self.room = ChatRoom.objects.get(evento=self.evento)

    @patch("notifications.services.send_push_notification")
    def test_send_chat_message_notification(self, mock_send_push):
        message = ChatMessage.objects.create(
            room=self.room, user=self.sender, content="Test message"
        )

        send_chat_message_notification(message.id)

        self.assertTrue(mock_send_push.called)
        call_args = mock_send_push.call_args
        self.assertEqual(call_args[1]["user"], self.recipient)
        self.assertIn("Test Event", call_args[1]["title"])
        self.assertIn("Test message", call_args[1]["body"])
        self.assertEqual(call_args[1]["n_type"], "chat")

    @patch("notifications.services.send_push_notification")
    def test_notification_not_sent_to_sender(self, mock_send_push):
        message = ChatMessage.objects.create(
            room=self.room, user=self.sender, content="Test message"
        )

        send_chat_message_notification(message.id)

        for call in mock_send_push.call_args_list:
            user_arg = call[1]["user"]
            self.assertNotEqual(user_arg, self.sender)

    @patch("notifications.services.send_push_notification")
    def test_notification_not_sent_to_muted_users(self, mock_send_push):
        participant = ChatParticipant.objects.get(room=self.room, user=self.recipient)
        participant.is_muted = True
        participant.save()

        message = ChatMessage.objects.create(
            room=self.room, user=self.sender, content="Test message"
        )

        send_chat_message_notification(message.id)

        self.assertFalse(mock_send_push.called)

    def test_notification_handles_missing_message(self):
        try:
            send_chat_message_notification(99999)
        except Exception as e:
            self.fail(f"Task should handle missing message gracefully: {e}")

    @patch("notifications.services.send_push_notification")
    def test_notification_data_structure(self, mock_send_push):
        message = ChatMessage.objects.create(
            room=self.room, user=self.sender, content="Test message"
        )

        send_chat_message_notification(message.id)

        call_args = mock_send_push.call_args
        data = call_args[1]["data"]

        self.assertEqual(data["type"], "chat_message")
        self.assertEqual(data["evento_id"], str(self.evento.id))
        self.assertEqual(data["message_id"], str(message.id))
