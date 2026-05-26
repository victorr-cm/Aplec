import asyncio
import json
import logging

from channels.db import database_sync_to_async
from channels.generic.websocket import AsyncWebsocketConsumer

from django.conf import settings
from django.core.cache import cache
from django.utils import timezone

from .models import ChatMessage, ChatParticipant, ChatRoom
from .moderation import contains_banned_words
from .permissions import user_can_access_chat

logger = logging.getLogger(__name__)


class ChatConsumer(AsyncWebsocketConsumer):
    """
    Consumer para manejar conexiones WebSocket de chat por evento.
    """

    async def connect(self):
        self.user = self.scope["user"]
        self.evento_id = self.scope["url_route"]["kwargs"]["evento_id"]
        self.room_group_name = f"chat_{self.evento_id}"

        if self.user.is_anonymous:
            logger.warning(f"Anonymous user tried to connect to chat {self.evento_id}")
            await self.close(code=4001)
            return

        has_access = await user_can_access_chat(self.user, self.evento_id)
        if not has_access:
            logger.warning(f"User {self.user.id} has no access to chat {self.evento_id}")
            await self.close(code=4003)
            return

        room_exists = await self.ensure_chatroom_exists()
        if not room_exists:
            logger.error(f"ChatRoom for event {self.evento_id} does not exist")
            await self.close(code=4004)
            return

        await self.channel_layer.group_add(self.room_group_name, self.channel_name)

        await self.accept()

        await self.send_message_history()

        await self.update_last_read()

        logger.info(f"User {self.user.id} connected to chat {self.evento_id}")

    async def disconnect(self, close_code):
        if hasattr(self, "room_group_name"):
            await self.channel_layer.group_discard(self.room_group_name, self.channel_name)
            if hasattr(self, "user") and hasattr(self, "evento_id"):
                logger.info(f"User {self.user.id} disconnected from chat {self.evento_id}")

    async def receive(self, text_data):
        """
        Maneja mensajes recibidos del cliente.
        Tipos de mensajes:
        - message: enviar mensaje de chat
        - typing: indicador de escritura
        - read: actualizar last_read_at
        """
        try:
            data = json.loads(text_data)
            message_type = data.get("type")

            if message_type == "message":
                await self.handle_chat_message(data)
            elif message_type == "typing":
                await self.handle_typing_indicator(data)
            elif message_type == "read":
                await self.update_last_read()
            else:
                logger.warning(f"Unknown message type: {message_type}")

        except json.JSONDecodeError:
            logger.error(f"Invalid JSON received: {text_data}")
        except Exception as e:
            logger.error(f"Error in receive: {e}")

    async def handle_chat_message(self, data):
        """
        Procesa y envía un mensaje de chat.
        """
        if await self.is_room_readonly():
            await self.send_error("El chat es de solo lectura.")
            return

        content = data.get("content", "").strip()

        max_length = getattr(settings, "CHAT_MESSAGE_MAX_LENGTH", 500)
        if not content or len(content) > max_length:
            await self.send_error("Mensaje inválido (vacío o muy largo)")
            return

        if not await self.check_rate_limit():
            await self.send_error("Demasiados mensajes. Espera un momento.")
            return

        has_banned, banned_words = contains_banned_words(content)
        if has_banned:
            await self.send_error(
                f"Mensaje contiene palabras prohibidas: {', '.join(banned_words)}"
            )
            return

        message = await self.save_message(content)

        if not message:
            await self.send_error("Error al guardar mensaje")
            return

        message_data = await self.serialize_message(message)

        await self.channel_layer.group_send(
            self.room_group_name,
            {
                "type": "chat_message",
                "message": message_data,
            },
        )

        asyncio.ensure_future(self.trigger_push_notification(message))

    async def handle_typing_indicator(self, data):
        """
        Propaga indicador de 'escribiendo...' a otros usuarios.
        """
        is_typing = data.get("is_typing", False)

        await self.channel_layer.group_send(
            self.room_group_name,
            {
                "type": "typing_indicator",
                "user_id": self.user.id,
                "username": self.user.username or self.user.email,
                "is_typing": is_typing,
            },
        )

    async def chat_message(self, event):
        """
        Recibe mensaje del channel layer y lo envía al WebSocket.
        """
        await self.send(
            text_data=json.dumps(
                {
                    "type": "message",
                    "data": event["message"],
                }
            )
        )

    async def typing_indicator(self, event):
        """
        Recibe indicador de typing y lo reenvía (excepto al propio usuario).
        """
        if event["user_id"] != self.user.id:
            await self.send(
                text_data=json.dumps(
                    {
                        "type": "typing",
                        "user_id": event["user_id"],
                        "username": event["username"],
                        "is_typing": event["is_typing"],
                    }
                )
            )

    async def message_deleted(self, event):
        """
        Notifica que un mensaje fue eliminado.
        """
        await self.send(
            text_data=json.dumps(
                {
                    "type": "message_deleted",
                    "message_id": event["message_id"],
                }
            )
        )

    async def send_error(self, error_message):
        """
        Envía un mensaje de error al cliente.
        """
        await self.send(
            text_data=json.dumps(
                {
                    "type": "error",
                    "message": error_message,
                }
            )
        )

    async def send_message_history(self):
        """
        Envía los últimos 50 mensajes al conectar.
        """
        messages = await self.get_recent_messages(limit=50)
        await self.send(
            text_data=json.dumps(
                {
                    "type": "history",
                    "messages": messages,
                }
            )
        )

    @database_sync_to_async
    def ensure_chatroom_exists(self):
        """
        Verifica que existe la sala de chat.
        """
        return ChatRoom.objects.filter(evento_id=self.evento_id).exists()

    @database_sync_to_async
    def is_room_readonly(self):
        from django.utils import timezone as tz

        room = ChatRoom.objects.get(evento_id=self.evento_id)
        if not room.is_active:
            return True
        return room.readonly_after is not None and tz.now() > room.readonly_after

    @database_sync_to_async
    def save_message(self, content):
        """
        Guarda mensaje en la base de datos.
        """
        try:
            room = ChatRoom.objects.get(evento_id=self.evento_id)
            message = ChatMessage.objects.create(
                room=room,
                user=self.user,
                content=content,
            )
            return message
        except Exception as e:
            logger.error(f"Error saving message: {e}")
            return None

    @database_sync_to_async
    def serialize_message(self, message):
        """
        Serializa un mensaje para envío por WebSocket.
        """
        user_badge = None
        if hasattr(message.user, "user_badges"):
            latest_badge = (
                message.user.user_badges.select_related("badge").order_by("-earned_at").first()
            )
            if latest_badge:
                user_badge = {
                    "name": latest_badge.badge.name,
                    "icon_url": latest_badge.badge.icon_url,
                }

        return {
            "id": message.id,
            "user": {
                "id": message.user.id,
                "username": message.user.username or message.user.email,
                "avatar": message.user.avatar.url if message.user.avatar else None,
                "badge": user_badge,
            },
            "content": message.content,
            "created_at": message.created_at.isoformat(),
            "is_deleted": message.is_deleted,
        }

    @database_sync_to_async
    def get_recent_messages(self, limit=50):
        """
        Obtiene los mensajes recientes de la sala.
        """
        from django.db.models import Prefetch

        from gamification.models import UserBadge

        room = ChatRoom.objects.get(evento_id=self.evento_id)
        messages = (
            ChatMessage.objects.filter(room=room, is_deleted=False)
            .select_related("user")
            .prefetch_related(
                Prefetch(
                    "user__user_badges",
                    queryset=UserBadge.objects.select_related("badge").order_by("-earned_at"),
                )
            )
            .order_by("-created_at")[:limit]
        )

        serialized = []
        for msg in reversed(list(messages)):
            user_badge = None
            badges = list(msg.user.user_badges.all())
            if badges:
                latest_badge = badges[0]
                user_badge = {
                    "name": latest_badge.badge.name,
                    "icon_url": latest_badge.badge.icon_url,
                }

            serialized.append(
                {
                    "id": msg.id,
                    "user": {
                        "id": msg.user.id,
                        "username": msg.user.username or msg.user.email,
                        "avatar": msg.user.avatar.url if msg.user.avatar else None,
                        "badge": user_badge,
                    },
                    "content": msg.content,
                    "created_at": msg.created_at.isoformat(),
                    "is_deleted": msg.is_deleted,
                }
            )

        return serialized

    @database_sync_to_async
    def update_last_read(self):
        """
        Actualiza el timestamp de última lectura del participante.
        """
        try:
            room = ChatRoom.objects.get(evento_id=self.evento_id)
            ChatParticipant.objects.update_or_create(
                room=room, user=self.user, defaults={"last_read_at": timezone.now()}
            )
        except Exception as e:
            logger.error(f"Error updating last_read: {e}")

    @database_sync_to_async
    def check_rate_limit(self):
        """
        Verifica rate limiting usando configuración de settings.
        """
        rate_limit_messages = getattr(settings, "CHAT_RATE_LIMIT_MESSAGES", 10)
        rate_limit_window = getattr(settings, "CHAT_RATE_LIMIT_WINDOW", 60)

        cache_key = f"chat_rate_limit_{self.user.id}_{self.evento_id}"

        message_count = cache.get(cache_key, 0)
        if message_count >= rate_limit_messages:
            return False

        cache.set(cache_key, message_count + 1, rate_limit_window)
        return True

    @database_sync_to_async
    def trigger_push_notification(self, message):
        try:
            from chat.tasks import send_chat_message_notification

            send_chat_message_notification.delay(message.id)
        except Exception as e:
            logger.error(f"Error triggering push notification for message {message.id}: {e}")
