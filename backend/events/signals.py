from django.db.models.signals import post_save
from django.dispatch import receiver

from .models import Asistencia
from .utils.comarcas import actualizar_comarca_desde_coordenadas


@receiver(post_save, sender=Asistencia)
def sync_comarca_on_attendance_completed(sender, instance, **kwargs):
    if instance.status != "completada":
        return

    ubicacion = instance.evento.ubicacion
    if ubicacion:
        actualizar_comarca_desde_coordenadas(ubicacion)
