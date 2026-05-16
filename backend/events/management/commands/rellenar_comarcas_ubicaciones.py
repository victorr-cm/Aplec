from django.core.management.base import BaseCommand

from events.models import Ubicacion
from events.utils.comarcas import actualizar_comarca_desde_coordenadas


class Command(BaseCommand):
    help = "Rellena ubicacion.comarca a partir de latitud/longitud (43 comarcas canónicas)."

    def handle(self, *args, **options):
        actualizadas = 0
        sin_comarca = 0

        for ubicacion in Ubicacion.objects.exclude(latitud__isnull=True).exclude(
            longitud__isnull=True
        ):
            anterior = ubicacion.comarca
            comarca = actualizar_comarca_desde_coordenadas(ubicacion)
            if comarca:
                if comarca != anterior:
                    actualizadas += 1
            else:
                sin_comarca += 1

        total = Ubicacion.objects.count()

        self.stdout.write(
            self.style.SUCCESS(
                f"Comarcas actualizadas: {actualizadas}. "
                f"Sin comarca detectable (fuera de CAT): {sin_comarca}. "
                f"Total ubicaciones: {total}."
            )
        )
