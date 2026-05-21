from channels.routing import URLRouter
from channels.testing import WebsocketCommunicator

from django.contrib.auth import get_user_model
from django.test import TransactionTestCase, override_settings
from django.urls import path
from django.utils import timezone

from chat.consumers import ChatConsumer
from chat.models import ChatRoom
from events.models import Asistencia, Evento, Ubicacion

User = get_user_model()


def make_app(user):
    """Test ASGI app that injects a user into scope (bypasses JWT middleware)."""

    class InjectUserMiddleware:
        def __init__(self, app):
            self.app = app

        async def __call__(self, scope, receive, send):
            scope["user"] = user
            await self.app(scope, receive, send)

    return InjectUserMiddleware(
        URLRouter([path("ws/chat/<int:evento_id>/", ChatConsumer.as_asgi())])
    )


@override_settings(CHANNEL_LAYERS={"default": {"BACKEND": "channels.layers.InMemoryChannelLayer"}})
class ChatConsumerTest(TransactionTestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="consumer@test.com", password="pass")
        self.ubicacion = Ubicacion.objects.create(
            direccion="Test", comarca="Barcelonès", latitud=41.3851, longitud=2.1734
        )
        self.evento = Evento.objects.create(
            titulo="Consumer Test",
            descripcion="x",
            ubicacion=self.ubicacion,
            fecha_inicio=timezone.now().date(),
        )
        Asistencia.objects.create(user=self.user, evento=self.evento)
        self.room = ChatRoom.objects.get(evento=self.evento)

    async def test_authorized_user_can_connect(self):
        app = make_app(self.user)
        communicator = WebsocketCommunicator(app, f"/ws/chat/{self.evento.id}/")
        connected, _ = await communicator.connect()
        self.assertTrue(connected)
        # Server sends history on connect
        response = await communicator.receive_json_from()
        self.assertEqual(response["type"], "history")
        await communicator.disconnect()

    async def test_anonymous_user_cannot_connect(self):
        from django.contrib.auth.models import AnonymousUser

        app = make_app(AnonymousUser())
        communicator = WebsocketCommunicator(app, f"/ws/chat/{self.evento.id}/")
        connected, code = await communicator.connect()
        self.assertFalse(connected)
        self.assertEqual(code, 4001)

    async def test_active_room_accepts_message(self):
        app = make_app(self.user)
        communicator = WebsocketCommunicator(app, f"/ws/chat/{self.evento.id}/")
        await communicator.connect()
        await communicator.receive_json_from()  # consume history

        await communicator.send_json_to({"type": "message", "content": "Hello"})
        response = await communicator.receive_json_from()
        self.assertEqual(response["type"], "message")
        self.assertEqual(response["data"]["content"], "Hello")
        await communicator.disconnect()

    async def test_readonly_room_rejects_message(self):
        self.room.readonly_after = timezone.now() - timezone.timedelta(days=1)
        await self.room.asave()

        app = make_app(self.user)
        communicator = WebsocketCommunicator(app, f"/ws/chat/{self.evento.id}/")
        await communicator.connect()
        await communicator.receive_json_from()  # consume history

        await communicator.send_json_to({"type": "message", "content": "Late message"})
        response = await communicator.receive_json_from()
        self.assertEqual(response["type"], "error")
        await communicator.disconnect()
