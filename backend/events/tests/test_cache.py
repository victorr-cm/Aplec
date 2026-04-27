from datetime import date

from django.core.cache import cache
from django.test import override_settings

from rest_framework import status
from rest_framework.test import APITestCase

from events.models import Categoria, Evento, Ubicacion

LOCMEM_CACHE = {
    "default": {
        "BACKEND": "django.core.cache.backends.locmem.LocMemCache",
    }
}


@override_settings(CACHES=LOCMEM_CACHE)
class CategoriasCacheTest(APITestCase):

    def setUp(self):
        cache.clear()
        Categoria.objects.create(nombre="Musica", activa=True)
        Categoria.objects.create(nombre="Teatro", activa=True)

    def tearDown(self):
        cache.clear()

    def test_categorias_cached_on_second_request(self):
        """La segunda llamada a /categorias/ no debe ejecutar queries a DB."""
        # Primera llamada — popula la caché
        r1 = self.client.get("/api/categorias/")
        self.assertEqual(r1.status_code, status.HTTP_200_OK)

        # Segunda llamada — debe venir del caché (0 queries)
        with self.assertNumQueries(0):
            r2 = self.client.get("/api/categorias/")
        self.assertEqual(r2.status_code, status.HTTP_200_OK)
        self.assertEqual(r1.data, r2.data)


@override_settings(CACHES=LOCMEM_CACHE)
class MapaCacheTest(APITestCase):

    def setUp(self):
        cache.clear()
        ubi = Ubicacion.objects.create(latitud="41.39", longitud="2.15", ciudad="Barcelona")
        for i in range(5):
            Evento.objects.create(
                titulo=f"Evento {i}",
                ubicacion=ubi,
                fecha_inicio=date(2026, 6, i + 1),
                activo=True,
            )

    def tearDown(self):
        cache.clear()

    def test_mapa_cached_on_second_request(self):
        """La segunda llamada idéntica a /eventos/mapa/ no debe hacer queries a DB."""
        r1 = self.client.get("/api/eventos/mapa/")
        self.assertEqual(r1.status_code, status.HTTP_200_OK)

        with self.assertNumQueries(0):
            r2 = self.client.get("/api/eventos/mapa/")
        self.assertEqual(r2.status_code, status.HTTP_200_OK)

    def test_mapa_hard_cap_300(self):
        """El mapa nunca debe devolver más de 300 eventos."""
        ubi = Ubicacion.objects.create(latitud="41.98", longitud="2.82", ciudad="Girona")
        # Crear 350 eventos
        Evento.objects.bulk_create(
            [
                Evento(
                    titulo=f"Extra {i}",
                    ubicacion=ubi,
                    fecha_inicio=date(2026, 7, 1),
                    activo=True,
                )
                for i in range(350)
            ]
        )
        r = self.client.get("/api/eventos/mapa/")
        self.assertEqual(r.status_code, status.HTTP_200_OK)
        self.assertLessEqual(len(r.data), 300)


@override_settings(CACHES=LOCMEM_CACHE)
class EventosListCacheTest(APITestCase):

    def setUp(self):
        cache.clear()
        ubi = Ubicacion.objects.create(latitud="41.39", longitud="2.15", ciudad="Barcelona")
        Evento.objects.create(
            titulo="Jazz Night",
            ubicacion=ubi,
            fecha_inicio=date(2026, 5, 10),
            activo=True,
        )

    def tearDown(self):
        cache.clear()

    def test_eventos_list_cached_on_second_request(self):
        """La segunda llamada con los mismos params no debe hacer queries a DB."""
        r1 = self.client.get("/api/eventos/?ciudad=barcelona")
        self.assertEqual(r1.status_code, status.HTTP_200_OK)

        with self.assertNumQueries(0):
            r2 = self.client.get("/api/eventos/?ciudad=barcelona")
        self.assertEqual(r2.status_code, status.HTTP_200_OK)

    def test_diferentes_params_diferentes_caches(self):
        """Requests con params distintos no interfieren entre sí."""
        r1 = self.client.get("/api/eventos/?ciudad=barcelona")
        r2 = self.client.get("/api/eventos/?ciudad=girona")
        self.assertEqual(r1.status_code, status.HTTP_200_OK)
        self.assertEqual(r2.status_code, status.HTTP_200_OK)
        # No deben ser el mismo resultado si hay datos distintos
