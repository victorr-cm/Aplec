import logging

from celery import shared_task

from django.contrib.auth import get_user_model

from .models import ChatMessage, ChatParticipant

User = get_user_model()
logger = logging.getLogger(__name__)


@shared_task
def send_chat_message_notification(message_id):
    """
    Envía notificaciones push a participantes del chat que no están conectados.
    """
    try:
        message = ChatMessage.objects.select_related("room", "user", "room__evento").get(
            id=message_id
        )

        room = message.room
        sender = message.user
        evento = room.evento

        participants = (
            ChatParticipant.objects.filter(
                room=room,
                is_muted=False,
            )
            .exclude(user=sender)
            .select_related("user")
        )

        title = f"💬 {evento.titulo[:50]}"
        body = f"{sender.username or sender.email}: {message.content[:100]}"

        for participant in participants:
            from notifications.services import send_push_notification

            send_push_notification(
                user=participant.user,
                title=title,
                body=body,
                data={
                    "type": "chat_message",
                    "evento_id": str(evento.id),
                    "message_id": str(message.id),
                },
                n_type="chat",
                event=evento,
            )

        logger.info(f"Sent {participants.count()} push notifications for message {message_id}")

    except ChatMessage.DoesNotExist:
        logger.error(f"ChatMessage {message_id} not found")
    except Exception as e:
        logger.error(f"Error sending chat notifications: {e}")
