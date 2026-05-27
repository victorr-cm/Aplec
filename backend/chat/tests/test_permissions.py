from asgiref.sync import sync_to_async

from django.contrib.auth import get_user_model
from django.contrib.auth.models import AnonymousUser
from django.test import TestCase, TransactionTestCase
from django.utils import timezone

from chat.permissions import (
    user_can_access_chat,
    user_can_access_chat_sync,
    user_can_moderate_chat,
    user_can_moderate_chat_sync,
)
from events.models import Asistencia, Evento, EventoUsuario, SolicitudAcceso, Ubicacion

User = get_user_model()


class PermissionsTest(TransactionTestCase):
    def setUp(self):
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

    async def test_user_can_access_chat_with_asistencia(self):
        await sync_to_async(Asistencia.objects.create)(user=self.user, evento=self.evento)

        can_access = await user_can_access_chat(self.user, self.evento.id)
        self.assertTrue(can_access)

    async def test_user_cannot_access_chat_without_asistencia(self):
        can_access = await user_can_access_chat(self.other_user, self.evento.id)
        self.assertFalse(can_access)

    async def test_anonymous_user_cannot_access_chat(self):
        anon = AnonymousUser()
        can_access = await user_can_access_chat(anon, self.evento.id)
        self.assertFalse(can_access)

    async def test_user_can_access_with_accepted_solicitud(self):
        creador = await sync_to_async(User.objects.create_user)(
            email="creator@test.com", password="testpass123"
        )

        evento_usuario = await sync_to_async(EventoUsuario.objects.create)(
            evento=self.evento, creador=creador
        )

        await sync_to_async(SolicitudAcceso.objects.create)(
            evento_usuario=evento_usuario,
            solicitante=self.user,
            estado="aceptada",
        )

        can_access = await user_can_access_chat(self.user, self.evento.id)
        self.assertTrue(can_access)

    async def test_creator_can_access_chat(self):
        creador = await sync_to_async(User.objects.create_user)(
            email="creator@test.com", password="testpass123"
        )

        await sync_to_async(EventoUsuario.objects.create)(evento=self.evento, creador=creador)

        can_access = await user_can_access_chat(creador, self.evento.id)
        self.assertTrue(can_access)

    async def test_creator_can_moderate_chat(self):
        creador = await sync_to_async(User.objects.create_user)(
            email="creator@test.com", password="testpass123"
        )

        await sync_to_async(EventoUsuario.objects.create)(evento=self.evento, creador=creador)

        can_moderate = await user_can_moderate_chat(creador, self.evento.id)
        self.assertTrue(can_moderate)

    async def test_regular_user_cannot_moderate_chat(self):
        await sync_to_async(Asistencia.objects.create)(user=self.user, evento=self.evento)

        can_moderate = await user_can_moderate_chat(self.user, self.evento.id)
        self.assertFalse(can_moderate)

    async def test_staff_can_moderate_chat(self):
        staff = await sync_to_async(User.objects.create_user)(
            email="staff@test.com", password="testpass123", is_staff=True
        )

        can_moderate = await user_can_moderate_chat(staff, self.evento.id)
        self.assertTrue(can_moderate)


class SyncPermissionsTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="sync@test.com", password="pass")
        self.other = User.objects.create_user(email="other@test.com", password="pass")
        self.ubicacion = Ubicacion.objects.create(
            direccion="Test", comarca="Barcelonès", latitud=41.3851, longitud=2.1734
        )
        self.evento = Evento.objects.create(
            titulo="Sync Test",
            descripcion="x",
            ubicacion=self.ubicacion,
            fecha_inicio=timezone.now().date(),
        )

    def test_user_can_access_sync_with_asistencia(self):
        Asistencia.objects.create(user=self.user, evento=self.evento)
        self.assertTrue(user_can_access_chat_sync(self.user, self.evento.id))

    def test_user_cannot_access_sync_without_asistencia(self):
        self.assertFalse(user_can_access_chat_sync(self.other, self.evento.id))

    def test_user_can_access_sync_with_accepted_solicitud(self):
        creador = User.objects.create_user(email="syncreator@test.com", password="pass")
        evento_usuario = EventoUsuario.objects.create(evento=self.evento, creador=creador)
        SolicitudAcceso.objects.create(
            evento_usuario=evento_usuario,
            solicitante=self.user,
            estado="aceptada",
        )
        self.assertTrue(user_can_access_chat_sync(self.user, self.evento.id))

    def test_creator_can_access_sync(self):
        creator = User.objects.create_user(email="creator@test.com", password="pass")
        EventoUsuario.objects.create(evento=self.evento, creador=creator)
        self.assertTrue(user_can_access_chat_sync(creator, self.evento.id))

    def test_creator_can_moderate_sync(self):
        creator = User.objects.create_user(email="creator@test.com", password="pass")
        EventoUsuario.objects.create(evento=self.evento, creador=creator)
        self.assertTrue(user_can_moderate_chat_sync(creator, self.evento.id))

    def test_regular_user_cannot_moderate_sync(self):
        Asistencia.objects.create(user=self.user, evento=self.evento)
        self.assertFalse(user_can_moderate_chat_sync(self.user, self.evento.id))
