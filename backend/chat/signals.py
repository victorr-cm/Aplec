from datetime import timedelta

from django.db.models.signals import post_save
from django.dispatch import receiver

from events.models import Asistencia, SolicitudAcceso

from .models import ChatParticipant, ChatRoom


@receiver(post_save, sender=Asistencia)
def create_chatroom_on_asistencia(sender, instance, created, **kwargs):
    """
    Cuando un usuario confirma asistencia a un evento, asegurar que existe ChatRoom.
    """
    if created:
        evento = instance.evento
        room, _room_created = ChatRoom.objects.get_or_create(
            evento=evento,
            defaults={
                "is_active": True,
                "readonly_after": (
                    evento.fecha_fin + timedelta(days=7) if evento.fecha_fin else None
                ),
            },
        )

        ChatParticipant.objects.get_or_create(
            room=room,
            user=instance.user,
        )


@receiver(post_save, sender=SolicitudAcceso)
def create_chatroom_on_solicitud_aceptada(sender, instance, created, **kwargs):
    """
    Cuando se acepta una solicitud de acceso a evento privado, añadir al chat.
    """
    if instance.estado == "aceptada":
        evento = instance.evento_usuario.evento
        room, _room_created = ChatRoom.objects.get_or_create(
            evento=evento,
            defaults={
                "is_active": True,
                "readonly_after": (
                    evento.fecha_fin + timedelta(days=7) if evento.fecha_fin else None
                ),
            },
        )

        ChatParticipant.objects.get_or_create(
            room=room,
            user=instance.solicitante,
        )
