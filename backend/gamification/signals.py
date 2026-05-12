import logging
from datetime import timedelta

from django.db.models.signals import post_save
from django.dispatch import receiver

from events.models import Asistencia

from .models import Badge, UserBadge

logger = logging.getLogger(__name__)


def evaluate_racha_fines_semana(user, badge):
    """
    Evalúa si el usuario tiene una racha de fines de semana asistiendo a eventos.
    badge.condition_value puede contener 'weeks' (int) para la longitud de la racha.
    """
    required_weeks = badge.condition_value.get("weeks", 3)
    asistencias = (
        Asistencia.objects.filter(user=user)
        .select_related("evento")
        .order_by("-evento__fecha_inicio")
    )

    # Filtrar solo fines de semana (Sábado=5, Domingo=6 en Python weekday() es 0-6 lun-dom)
    # En Django, __week_day es 1=domingo, 7=sábado? No, eso depende de la DB.
    # Usaremos Python para estar seguros.
    fines_semana_asistidos = set()
    for asis in asistencias:
        if asis.evento.fecha_inicio:
            wd = asis.evento.fecha_inicio.weekday()
            if wd >= 5:  # Sábado o Domingo
                # Normalizar al Lunes de esa semana para identificar la semana
                lunes = asis.evento.fecha_inicio - timedelta(days=wd)
                fines_semana_asistidos.add(lunes)

    if len(fines_semana_asistidos) < required_weeks:
        return False

    # Comprobar racha consecutiva
    sorted_weeks = sorted(list(fines_semana_asistidos), reverse=True)
    current_streak = 1
    for i in range(len(sorted_weeks) - 1):
        if sorted_weeks[i] - sorted_weeks[i + 1] == timedelta(weeks=1):
            current_streak += 1
            if current_streak >= required_weeks:
                return True
        else:
            current_streak = 1

    return False


def evaluate_evento_madrugada(user, badge):
    """
    Evalúa si el usuario ha asistido a un evento que ocurre de madrugada.
    """
    # Buscamos en la última asistencia si el evento es de madrugada
    ultima_asistencia = Asistencia.objects.filter(user=user).latest("created_at")
    horario = ultima_asistencia.evento.horario or ""

    # Lógica simple de búsqueda de texto ya que horario es TextField
    keywords = ["23:", "00:", "01:", "02:", "03:", "04:", "madrugada", "nit"]
    return any(kw in horario.lower() for kw in keywords)


def evaluate_n_comarcas(user, badge):
    """
    Evalúa si el usuario ha visitado N comarcas distintas.
    """
    required_comarcas = badge.condition_value.get("n", 5)
    comarcas_visitadas = (
        Asistencia.objects.filter(user=user)
        .values_list("evento__ubicacion__comarca", flat=True)
        .distinct()
    )
    # Filtrar None y contar
    valid_comarcas = [c for c in comarcas_visitadas if c]
    return len(valid_comarcas) >= required_comarcas


@receiver(post_save, sender=Asistencia)
def evaluate_special_badges(sender, instance, **kwargs):
    # Solo evaluamos si la asistencia ha sido completada (validada por QR o GPS)
    if instance.status != "completada":
        return

    user = instance.user
    special_badges = Badge.objects.filter(is_special=True).exclude(awarded_to__user=user)

    for badge in special_badges:
        condition_met = False

        if badge.condition_type == "racha_fines_semana":
            condition_met = evaluate_racha_fines_semana(user, badge)
        elif badge.condition_type == "evento_madrugada":
            condition_met = evaluate_evento_madrugada(user, badge)
        elif badge.condition_type == "n_comarcas":
            condition_met = evaluate_n_comarcas(user, badge)

        if condition_met:
            UserBadge.objects.get_or_create(user=user, badge=badge)
            logger.info(f"Insignia especial '{badge.name}' otorgada a {user.email}")
