"""
Tareas Celery para notificaciones de chat.
Se implementará completamente en la Fase 6 (BE-6).
"""

from celery import shared_task


@shared_task
def send_chat_message_notification(message_id):
    """
    Placeholder: Envía notificaciones push cuando hay nuevos mensajes de chat.
    Implementación completa en BE-6.
    """
    pass
