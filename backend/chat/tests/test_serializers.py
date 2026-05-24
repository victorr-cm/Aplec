from django.contrib.auth import get_user_model
from django.test import TestCase
from django.utils import timezone

from chat.models import ChatMessage, ChatRoom
from chat.serializers import ChatMessageSerializer, ChatRoomSerializer, MessageReportSerializer
from events.models import Evento, Ubicacion

User = get_user_model()


class SerializersTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            email="test@test.com", password="testpass123", username="testuser"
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
        self.room = ChatRoom.objects.create(evento=self.evento)

    def test_chat_message_serializer(self):
        message = ChatMessage.objects.create(
            room=self.room, user=self.user, content="Test message"
        )

        serializer = ChatMessageSerializer(message)
        data = serializer.data

        self.assertEqual(data["content"], "Test message")
        self.assertEqual(data["user"], self.user.id)
        self.assertEqual(data["user_username"], "testuser")
        self.assertFalse(data["is_deleted"])

    def test_message_report_serializer_valid(self):
        message = ChatMessage.objects.create(room=self.room, user=self.user, content="Test")

        data = {"message": message.id, "reason": "spam", "details": "This is spam"}

        serializer = MessageReportSerializer(data=data)
        self.assertTrue(serializer.is_valid())

    def test_message_report_serializer_invalid_reason(self):
        message = ChatMessage.objects.create(room=self.room, user=self.user, content="Test")

        data = {"message": message.id, "reason": "invalid_reason", "details": "Test"}

        serializer = MessageReportSerializer(data=data)
        self.assertFalse(serializer.is_valid())

    def test_chat_room_serializer(self):
        serializer = ChatRoomSerializer(self.room)
        data = serializer.data

        self.assertEqual(data["evento"], self.evento.id)
        self.assertTrue(data["is_active"])
        self.assertIsNone(data["readonly_after"])
