from django.core.management.base import BaseCommand

from chat.models import MessageReport


class Command(BaseCommand):
    help = "Muestra reportes pendientes de revisión"

    def handle(self, *args, **options):
        pending_reports = MessageReport.objects.filter(status="pending").select_related(
            "message", "reporter"
        )

        if not pending_reports.exists():
            self.stdout.write(self.style.SUCCESS("No hay reportes pendientes."))
            return

        self.stdout.write(
            self.style.WARNING(f"\n{pending_reports.count()} reportes pendientes:\n")
        )

        for report in pending_reports:
            self.stdout.write(f"\nID: {report.id}")
            self.stdout.write(f"Mensaje ID: {report.message.id}")
            self.stdout.write(f"Contenido: {report.message.content[:100]}")
            self.stdout.write(f"Razón: {report.get_reason_display()}")
            self.stdout.write(f"Detalles: {report.details or 'N/A'}")
            self.stdout.write(f"Reportado por: {report.reporter.email}")
            self.stdout.write(f"Fecha: {report.created_at}")
            self.stdout.write(f"Evento ID: {report.message.room.evento_id}")
            self.stdout.write("-" * 80)

        self.stdout.write(self.style.SUCCESS(f"\nTotal: {pending_reports.count()} reportes\n"))
        self.stdout.write(
            "Usa el Admin de Django para revisar y tomar acciones sobre estos reportes."
        )
