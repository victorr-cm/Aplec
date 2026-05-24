from django.core.management.base import BaseCommand

from events.services.air_track_client import importar_eventos_air_track
from events.services.dataset_import import run_import


class Command(BaseCommand):
    help = "Importa eventos del dataset de la Generalitat (Dades Obertes)"

    def add_arguments(self, parser):
        parser.add_argument(
            "--limit",
            type=int,
            default=None,
            help="Limitar el numero de registros a importar (util en desarrollo)",
        )
        parser.add_argument(
            "--desde",
            type=str,
            default=None,
            help="Importar eventos con fecha_inicio >= esta fecha (YYYY-MM-DD)",
        )
        parser.add_argument(
            "--solo-activos",
            action="store_true",
            help="Importar solo eventos que no hayan finalizado (fecha_fin >= hoy)",
        )
        parser.add_argument(
            "--solo-futuros",
            action="store_true",
            help="Importar solo eventos con fecha_inicio >= hoy",
        )

    def handle(self, *args, **options):
        self.stdout.write(
            self.style.SUCCESS("Iniciando importación desde la API de Dades Obertes...")
        )

        result = run_import(
            limit=options.get("limit"),
            desde=options.get("desde"),
            solo_activos=options.get("solo_activos"),
            solo_futuros=options.get("solo_futuros"),
            on_page=lambda offset: self.stdout.write(f"Procesando página... offset {offset}"),
            on_item_error=lambda msg: self.stdout.write(self.style.WARNING(msg)),
        )

        self.stdout.write(
            self.style.SUCCESS(
                f"\nImportación completada:\n"
                f"- Creados: {result.creados}\n"
                f"- Saltados (ya existían): {result.saltados}\n"
                f"- Errores: {result.errores}"
            )
        )

        self.stdout.write(self.style.SUCCESS("\nImportando eventos de AirTrack..."))
        air_track = importar_eventos_air_track(stdout=self.stdout)
        self.stdout.write(
            self.style.SUCCESS(
                f"AirTrack completado:\n"
                f"- Creados: {air_track['creados']}\n"
                f"- Actualizados: {air_track['actualizados']}\n"
                f"- Errores: {air_track['errores']}"
            )
        )
