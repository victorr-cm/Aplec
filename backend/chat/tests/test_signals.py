from datetime import timedelta

from django.contrib.auth import get_user_model
from django.test import TestCase
from django.utils import timezone

from chat.models import ChatParticipant, ChatRoom
from events.models import Asistencia, Evento, EventoUsuario, SolicitudAcceso, Ubicacion

User = get_user_model()


class ChatSignalsTest(TestCase):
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

    def test_chatroom_created_on_asistencia(self):
        self.assertFalse(ChatRoom.objects.filter(evento=self.evento).exists())

        Asistencia.objects.create(user=self.user, evento=self.evento)

        self.assertTrue(ChatRoom.objects.filter(evento=self.evento).exists())

    def test_participant_added_on_asistencia(self):
        Asistencia.objects.create(user=self.user, evento=self.evento)

        room = ChatRoom.objects.get(evento=self.evento)
        self.assertTrue(ChatParticipant.objects.filter(room=room, user=self.user).exists())

    def test_readonly_after_set_on_asistencia(self):
        fecha_fin = timezone.now() + timedelta(days=3)
        self.evento.fecha_fin = fecha_fin.date()
        self.evento.save()

        Asistencia.objects.create(user=self.user, evento=self.evento)

        room = ChatRoom.objects.get(evento=self.evento)
        self.assertIsNotNone(room.readonly_after)

    def test_multiple_asistencias_same_room(self):
        user2 = User.objects.create_user(email="user2@test.com", password="testpass123")

        Asistencia.objects.create(user=self.user, evento=self.evento)
        Asistencia.objects.create(user=user2, evento=self.evento)

        self.assertEqual(ChatRoom.objects.filter(evento=self.evento).count(), 1)

        room = ChatRoom.objects.get(evento=self.evento)
        self.assertEqual(ChatParticipant.objects.filter(room=room).count(), 2)

    def test_chatroom_created_on_solicitud_aceptada(self):
        creador = User.objects.create_user(email="creator@test.com", password="testpass123")
        solicitante = User.objects.create_user(email="requester@test.com", password="testpass123")

        evento_usuario = EventoUsuario.objects.create(evento=self.evento, creador=creador)

        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=evento_usuario,
            solicitante=solicitante,
            estado="pendiente",
        )

        self.assertFalse(ChatRoom.objects.filter(evento=self.evento).exists())

        solicitud.estado = "aceptada"
        solicitud.save()

        self.assertTrue(ChatRoom.objects.filter(evento=self.evento).exists())

        room = ChatRoom.objects.get(evento=self.evento)
        self.assertTrue(ChatParticipant.objects.filter(room=room, user=solicitante).exists())
