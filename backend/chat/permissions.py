from channels.db import database_sync_to_async

from events.models import Asistencia, EventoUsuario, SolicitudAcceso


def user_can_access_chat_sync(user, evento_id: int) -> bool:
    if not user or user.is_anonymous:
        return False
    if EventoUsuario.objects.filter(evento_id=evento_id, creador=user).exists():
        return True
    if Asistencia.objects.filter(user=user, evento_id=evento_id).exists():
        return True
    return SolicitudAcceso.objects.filter(
        solicitante=user, evento_usuario__evento_id=evento_id, estado="aceptada"
    ).exists()


def user_can_moderate_chat_sync(user, evento_id: int) -> bool:
    if not user or user.is_anonymous:
        return False
    return (
        EventoUsuario.objects.filter(evento_id=evento_id, creador=user).exists() or user.is_staff
    )


@database_sync_to_async
def user_can_access_chat(user, evento_id):
    """
    Verifica si un usuario tiene permiso para acceder al chat de un evento.
    El creador del evento, los asistentes confirmados y los usuarios con
    solicitud de acceso aceptada pueden entrar.
    """
    if not user or user.is_anonymous:
        return False

    is_creator = EventoUsuario.objects.filter(evento_id=evento_id, creador=user).exists()
    if is_creator:
        return True

    has_asistencia = Asistencia.objects.filter(user=user, evento_id=evento_id).exists()

    if has_asistencia:
        return True

    has_accepted_request = SolicitudAcceso.objects.filter(
        solicitante=user, evento_usuario__evento_id=evento_id, estado="aceptada"
    ).exists()

    return has_accepted_request


@database_sync_to_async
def user_can_moderate_chat(user, evento_id):
    """
    Verifica si un usuario puede moderar el chat (eliminar mensajes).
    Solo el creador del evento privado puede moderar.
    """
    if not user or user.is_anonymous:
        return False

    is_creator = EventoUsuario.objects.filter(evento_id=evento_id, creador=user).exists()

    return is_creator or user.is_staff
