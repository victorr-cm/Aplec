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


@shared_task
def check_user_inactivity():
    """
    Tarea programada para identificar usuarios que llevan 2 semanas sin interactuar.
    """
    from django.contrib.auth import get_user_model
    from django.db.models import Max

    from chat.models import ChatMessage, ChatParticipant
    from events.models import Asistencia, Evento, EventoGuardado
    from feed.models import SwipeEvent

    from .models import Notification

    User = get_user_model()
    now = timezone.now()
    two_weeks_ago = now - timedelta(days=14)

    # Solo usuarios activos que tengan algún dispositivo registrado para recibir push
    users = User.objects.filter(is_active=True, fcm_devices__active=True).distinct()

    for user in users:
        # 1. Determinar última actividad (login o creación si nunca logueó)
        last_activity = user.last_login or user.created_at

        # 2. Buscar actividad en Swipes
        last_swipe = SwipeEvent.objects.filter(user=user).aggregate(Max("created_at"))[
            "created_at__max"
        ]
        if last_swipe and last_swipe > last_activity:
            last_activity = last_swipe

        # 3. Buscar actividad en Asistencias
        last_asistencia = Asistencia.objects.filter(user=user).aggregate(Max("created_at"))[
            "created_at__max"
        ]
        if last_asistencia and last_asistencia > last_activity:
            last_activity = last_asistencia

        # 4. Buscar actividad en Eventos Guardados
        last_guardado = EventoGuardado.objects.filter(usuario=user).aggregate(Max("created_at"))[
            "created_at__max"
        ]
        if last_guardado and last_guardado > last_activity:
            last_activity = last_guardado

        # 5. Buscar actividad en Chat
        last_msg = ChatMessage.objects.filter(user=user).aggregate(Max("created_at"))[
            "created_at__max"
        ]
        if last_msg and last_msg > last_activity:
            last_activity = last_msg

        last_read = ChatParticipant.objects.filter(user=user).aggregate(Max("last_read_at"))[
            "last_read_at__max"
        ]
        if last_read and last_read > last_activity:
            last_activity = last_read

        # Evaluar si la última actividad fue hace más de 14 días
        if last_activity < two_weeks_ago:
            # Comprobar si ya enviamos una notificación de inactividad en los últimos 14 días
            # para no ser spamers (la enviamos máximo una vez cada 2 semanas)
            last_notif = (
                Notification.objects.filter(user=user, type="inactividad")
                .order_by("-created_at")
                .first()
            )

            if not last_notif or last_notif.created_at < two_weeks_ago:
                # Contar eventos nuevos desde su última actividad para dar valor al mensaje
                new_events_count = Evento.objects.filter(
                    created_at__gt=last_activity, activo=True
                ).count()

                title = "¡Te echamos de menos!"
                if new_events_count > 0:
                    body = f"¡Hay {new_events_count} nuevos eventos esperándote en Aplec!"
                else:
                    body = "¡Hay nuevos eventos esperándote! Entra para no perderte nada."

                send_push_notification(user, title, body, n_type="inactividad")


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
