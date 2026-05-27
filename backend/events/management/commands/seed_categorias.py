from django.core.cache import cache
from django.core.management.base import BaseCommand

from events.models import Categoria


class Command(BaseCommand):
    help = "Crea las 12 categorías base de L'APLEC"

    def handle(self, *args, **kwargs):
        categorias = [
            "Música",
            "Teatre",
            "Dansa",
            "Cinema",
            "Exposicions",
            "Museus i patrimoni",
            "Literatura",
            "Tradicions i cultura popular",
            "Infantil i familiar",
            "Gastronomia",
            "Esports i natura",
            "Altres",
        ]

        creadas = 0
        for nombre in categorias:
            _cat, created = Categoria.objects.get_or_create(nombre=nombre)
            if created:
                creadas += 1
                self.stdout.write(f"  ✓ {nombre}")
            else:
                self.stdout.write(f"  - {nombre} (ya existe)")

        cache.delete("categorias_list")
        self.stdout.write(f"\nTotal creadas: {creadas}")
