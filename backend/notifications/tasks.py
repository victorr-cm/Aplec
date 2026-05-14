from datetime import timedelta

from celery import shared_task

from django.utils import timezone

from events.models import Asistencia, Evento, SolicitudAcceso

from .services import send_push_notification


@shared_task
def check_upcoming_events_reminders():
    """
    Tarea programada para enviar recordatorios de eventos próximos.
    Se ejecuta periódicamente (ej: cada hora).
    """
    today = timezone.now().date()
    tomorrow = today + timedelta(days=1)

    # 1. Buscar eventos que empiezan mañana (Recordatorio 24h)
    events_tomorrow = Evento.objects.filter(fecha_inicio=tomorrow, activo=True)
    for event in events_tomorrow:
        notify_assistants(event, "Recordatorio: Mañana", f"Tu evento '{event.titulo}' es mañana.")

    # 2. Buscar eventos que empiezan hoy (Recordatorio día del evento)
    # Nota: Como no hay TimeField, enviamos un recordatorio genérico el mismo día.
    events_today = Evento.objects.filter(fecha_inicio=today, activo=True)
    for event in events_today:
        notify_assistants(event, "¡Es hoy!", f"Hoy tienes una cita en '{event.titulo}'.")


def notify_assistants(event, title, body):
    """
    Encuentra asistentes confirmados y les envía la notificación.
    """
    # Usuarios por Asistencia (públicos/favoritos)
    asistentes_ids = Asistencia.objects.filter(evento=event).values_list("user_id", flat=True)

    # Usuarios por SolicitudAcceso aceptada (privados)
    solicitantes_ids = SolicitudAcceso.objects.filter(
        evento_usuario__evento=event, estado="aceptada"
    ).values_list("solicitante_id", flat=True)

    # Unir y eliminar duplicados
    all_user_ids = set(asistentes_ids) | set(solicitantes_ids)

    from django.contrib.auth import get_user_model

    user_model = get_user_model()
    users = user_model.objects.filter(id__in=all_user_ids)

    for user in users:
        send_push_notification(user, title, body)
