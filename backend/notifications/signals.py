from django.conf import settings
from django.db.models.signals import post_save
from django.dispatch import receiver

from events.models import SolicitudAcceso


@receiver(post_save, sender=SolicitudAcceso)
def create_notification_on_request(sender, instance, created, **kwargs):
    if created:
        # El organizador es el creador del EventoUsuario
        organizador = instance.evento_usuario.creador
        evento_titulo = instance.evento_usuario.evento.titulo

        from .services import send_push_notification

        send_push_notification(
            user=organizador,
            title="Nueva solicitud",
            body=f"Nueva solicitud de unión a {evento_titulo}",
            n_type="solicitud",
            event=instance.evento_usuario.evento,
        )


@receiver(post_save, sender=settings.AUTH_USER_MODEL)
def create_user_notification_settings(sender, instance, created, **kwargs):
    """
    Crea automáticamente los ajustes de notificación para un nuevo usuario.
    """
    if created:
        from .models import UserNotificationSetting

        UserNotificationSetting.objects.get_or_create(user=instance)
