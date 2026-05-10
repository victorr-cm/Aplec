import json
import logging

from channels.generic.websocket import AsyncWebsocketConsumer

logger = logging.getLogger(__name__)


class ChatConsumer(AsyncWebsocketConsumer):
    """
    Consumer temporal para verificar configuración de Channels.
    Se implementará completamente en la Fase 3 (BE-3).
    """

    async def connect(self):
        self.user = self.scope["user"]
        self.evento_id = self.scope["url_route"]["kwargs"]["evento_id"]
        self.room_group_name = f"chat_{self.evento_id}"

        # Verificar autenticación
        if self.user.is_anonymous:
            logger.warning(f"Anonymous user tried to connect to chat {self.evento_id}")
            await self.close(code=4001)
            return

        # Unirse al grupo de canal
        await self.channel_layer.group_add(self.room_group_name, self.channel_name)

        await self.accept()

        # Enviar mensaje de bienvenida
        await self.send(
            text_data=json.dumps(
                {
                    "type": "connection_established",
                    "message": f"Conectado al chat del evento {self.evento_id}",
                    "user_id": self.user.id,
                }
            )
        )

        logger.info(f"User {self.user.id} connected to chat {self.evento_id}")

    async def disconnect(self, close_code):
        # Salir del grupo
        if hasattr(self, "room_group_name"):
            await self.channel_layer.group_discard(self.room_group_name, self.channel_name)
            if hasattr(self, "user") and hasattr(self, "evento_id"):
                logger.info(f"User {self.user.id} disconnected from chat {self.evento_id}")

    async def receive(self, text_data):
        """
        Maneja mensajes recibidos del cliente.
        Por ahora solo hace echo del mensaje.
        """
        try:
            data = json.loads(text_data)

            # Echo simple para testing
            await self.send(
                text_data=json.dumps(
                    {
                        "type": "echo",
                        "message": f"Received: {data.get('message', 'no message')}",
                        "original_data": data,
                    }
                )
            )

        except json.JSONDecodeError:
            logger.error(f"Invalid JSON received: {text_data}")
        except Exception as e:
            logger.error(f"Error in receive: {e}")
