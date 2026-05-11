from datetime import timedelta

from django.contrib.auth import get_user_model
from django.test import TestCase
from django.utils import timezone

from chat.models import ChatMessage, ChatParticipant, ChatRoom, MessageReport
from events.models import Evento, Ubicacion

User = get_user_model()


class ChatRoomModelTest(TestCase):
    def setUp(self):
        self.ubicacion = Ubicacion.objects.create(
            direccion="Test Address",
            comarca="Barcelonès",
            latitud=41.3851,
            longitud=2.1734,
        )
        self.evento = Evento.objects.create(
            titulo="Test Event",
            descripcion="Test Description",
            ubicacion=self.ubicacion,
            fecha_inicio=timezone.now().date(),
        )

    def test_create_chatroom(self):
        room = ChatRoom.objects.create(evento=self.evento)
        self.assertEqual(room.evento, self.evento)
        self.assertTrue(room.is_active)
        self.assertIsNone(room.readonly_after)

    def test_readonly_after(self):
        fecha_fin = timezone.now() + timedelta(days=2)
        self.evento.fecha_fin = fecha_fin.date()
        self.evento.save()

        readonly_date = fecha_fin + timedelta(days=7)
        room = ChatRoom.objects.create(evento=self.evento, readonly_after=readonly_date)

        self.assertIsNotNone(room.readonly_after)
        self.assertEqual(room.readonly_after, readonly_date)

    def test_chatroom_str(self):
        room = ChatRoom.objects.create(evento=self.evento)
        self.assertIn("Test Event", str(room))


class ChatMessageModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="test@test.com", password="testpass123")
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

    def test_create_message(self):
        message = ChatMessage.objects.create(room=self.room, user=self.user, content="Hello world")
        self.assertEqual(message.content, "Hello world")
        self.assertFalse(message.is_deleted)
        self.assertIsNone(message.deleted_at)
        self.assertIsNone(message.deleted_by)

    def test_message_ordering(self):
        msg1 = ChatMessage.objects.create(room=self.room, user=self.user, content="First")
        msg2 = ChatMessage.objects.create(room=self.room, user=self.user, content="Second")
        messages = list(ChatMessage.objects.all())
        self.assertEqual(messages[0], msg1)
        self.assertEqual(messages[1], msg2)

    def test_soft_delete_message(self):
        moderator = User.objects.create_user(email="mod@test.com", password="testpass123")
        message = ChatMessage.objects.create(
            room=self.room, user=self.user, content="Test message"
        )

        message.is_deleted = True
        message.deleted_at = timezone.now()
        message.deleted_by = moderator
        message.save()

        self.assertTrue(message.is_deleted)
        self.assertIsNotNone(message.deleted_at)
        self.assertEqual(message.deleted_by, moderator)

    def test_message_str(self):
        message = ChatMessage.objects.create(
            room=self.room, user=self.user, content="Test message"
        )
        self.assertIn("test@test.com", str(message))
        self.assertIn("Test message", str(message))


class ChatParticipantModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="test@test.com", password="testpass123")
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

    def test_create_participant(self):
        participant = ChatParticipant.objects.create(room=self.room, user=self.user)
        self.assertEqual(participant.room, self.room)
        self.assertEqual(participant.user, self.user)
        self.assertFalse(participant.is_muted)
        self.assertIsNotNone(participant.last_read_at)

    def test_update_last_read(self):
        participant = ChatParticipant.objects.create(room=self.room, user=self.user)
        old_read_at = participant.last_read_at

        new_time = timezone.now()
        participant.last_read_at = new_time
        participant.save()

        self.assertGreater(participant.last_read_at, old_read_at)

    def test_mute_participant(self):
        participant = ChatParticipant.objects.create(room=self.room, user=self.user)
        self.assertFalse(participant.is_muted)

        participant.is_muted = True
        participant.save()

        self.assertTrue(participant.is_muted)


class MessageReportModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="test@test.com", password="testpass123")
        self.reporter = User.objects.create_user(email="reporter@test.com", password="testpass123")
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
        self.message = ChatMessage.objects.create(
            room=self.room, user=self.user, content="Offensive message"
        )

    def test_create_report(self):
        report = MessageReport.objects.create(
            message=self.message,
            reporter=self.reporter,
            reason="offensive",
            details="This is offensive",
        )
        self.assertEqual(report.status, "pending")
        self.assertEqual(report.reason, "offensive")
        self.assertEqual(report.details, "This is offensive")
        self.assertIsNone(report.reviewed_at)
        self.assertIsNone(report.reviewed_by)

    def test_report_unique_constraint(self):
        MessageReport.objects.create(message=self.message, reporter=self.reporter, reason="spam")

        with self.assertRaises(Exception):
            MessageReport.objects.create(
                message=self.message, reporter=self.reporter, reason="offensive"
            )

    def test_report_status_choices(self):
        report = MessageReport.objects.create(
            message=self.message, reporter=self.reporter, reason="spam"
        )

        valid_statuses = ["pending", "reviewed", "action_taken", "dismissed"]
        for status in valid_statuses:
            report.status = status
            report.save()
            self.assertEqual(report.status, status)

    def test_report_str(self):
        report = MessageReport.objects.create(
            message=self.message, reporter=self.reporter, reason="spam"
        )
        self.assertIn("reporter@test.com", str(report))
        self.assertIn("spam", str(report))
