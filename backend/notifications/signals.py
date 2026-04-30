from django.db.models.signals import post_save
from django.dispatch import receiver

from events.models import SolicitudAcceso

from .models import Notification


@receiver(post_save, sender=SolicitudAcceso)
def create_notification_on_request(sender, instance, created, **kwargs):
    if created:
        # El organizador es el creador del EventoUsuario
        organizador = instance.evento_usuario.creador
        evento_titulo = instance.evento_usuario.evento.titulo

        Notification.objects.create(
            user=organizador,
            type="solicitud",
            message=f"Nueva solicitud de unión a {evento_titulo}",
            event=instance.evento_usuario.evento,
        )
