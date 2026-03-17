from datetime import date

from rest_framework import status
from rest_framework.test import APITestCase

from .models import Categoria, Evento, EventoDataset, Ubicacion


class EventsApiTests(APITestCase):
    def setUp(self):
        self.categoria_trad = Categoria.objects.create(nombre="Tradicional", activa=True)
        self.categoria_musica = Categoria.objects.create(nombre="Musica", activa=True)
        self.categoria_inactiva = Categoria.objects.create(nombre="Oculta", activa=False)

        self.ubicacion_bcn = Ubicacion.objects.create(
            latitud="41.390205",
            longitud="2.154007",
            ciudad="Barcelona",
            comarca="Barcelones",
            direccion="Plaza Catalunya",
            codigo_postal="08002",
        )
        self.ubicacion_gir = Ubicacion.objects.create(
            latitud="41.979401",
            longitud="2.821426",
            ciudad="Girona",
            comarca="Girones",
            direccion="Rambla 1",
            codigo_postal="17001",
        )

        self.evento_a = Evento.objects.create(
            titulo="Festa Major",
            descripcion="Cultura y tradicion",
            modalidad="popular",
            ubicacion=self.ubicacion_bcn,
            precio_entrada="0.00",
            es_gratuito=True,
            fecha_inicio=date(2026, 5, 10),
            fecha_fin=date(2026, 5, 12),
            imagen_url="https://example.com/festa.jpg",
            activo=True,
        )
        self.evento_a.categorias.add(self.categoria_trad)

        self.evento_b = Evento.objects.create(
            titulo="Concert Jazz",
            descripcion="Noche de jazz en directo",
            modalidad="musica",
            ubicacion=self.ubicacion_gir,
            precio_entrada="25.00",
            es_gratuito=False,
            fecha_inicio=date(2026, 5, 20),
            fecha_fin=date(2026, 5, 20),
            imagen_url="https://example.com/jazz.jpg",
            activo=True,
        )
        self.evento_b.categorias.add(self.categoria_musica)

        self.evento_c = Evento.objects.create(
            titulo="Fira Gastronomica",
            descripcion="Comida local y mercado",
            modalidad="gastronomia",
            ubicacion=self.ubicacion_bcn,
            precio_entrada="10.00",
            es_gratuito=False,
            fecha_inicio=date(2026, 6, 1),
            fecha_fin=date(2026, 6, 2),
            imagen_url="https://example.com/fira.jpg",
            activo=True,
        )
        self.evento_c.categorias.add(self.categoria_trad, self.categoria_musica)

        self.evento_inactivo = Evento.objects.create(
            titulo="Evento Inactivo",
            descripcion="No debe aparecer",
            modalidad="privado",
            ubicacion=self.ubicacion_bcn,
            precio_entrada="99.99",
            es_gratuito=False,
            fecha_inicio=date(2026, 7, 1),
            activo=False,
        )
        self.evento_inactivo.categorias.add(self.categoria_trad)

        EventoDataset.objects.create(
            evento=self.evento_b,
            external_id="ext-123",
            url_original="https://dataset.example/evento/123",
            raw_data={"fuente": "dataset-x"},
        )

    def _ids_from_results(self, response):
        return [item["id"] for item in response.data["results"]]

    def test_get_categorias_sin_auth(self):
        response = self.client.get("/api/categorias/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        nombres = [item["nombre"] for item in response.data]
        self.assertIn("Tradicional", nombres)
        self.assertIn("Musica", nombres)
        self.assertNotIn("Oculta", nombres)

    def test_eventos_listado_basico_paginado(self):
        response = self.client.get("/api/eventos/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("count", response.data)
        self.assertIn("results", response.data)
        ids = self._ids_from_results(response)
        self.assertIn(self.evento_a.id, ids)
        self.assertIn(self.evento_b.id, ids)
        self.assertIn(self.evento_c.id, ids)
        self.assertNotIn(self.evento_inactivo.id, ids)

    def test_eventos_search_titulo_descripcion(self):
        response = self.client.get("/api/eventos/?search=jazz")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_eventos_filtro_categoria_multiple(self):
        url = (
            f"/api/eventos/"
            f"?categoria={self.categoria_trad.id}"
            f"&categoria={self.categoria_musica.id}"
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_b.id, self.evento_c.id})

    def test_eventos_filtro_ciudad(self):
        response = self.client.get("/api/eventos/?ciudad=barc")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})

    def test_eventos_filtro_comarca(self):
        response = self.client.get("/api/eventos/?comarca=giron")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_eventos_filtro_rango_fechas(self):
        response = self.client.get("/api/eventos/?fecha_desde=2026-05-15&fecha_hasta=2026-05-31")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_eventos_filtro_precio_max(self):
        response = self.client.get("/api/eventos/?precio_max=10")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})

    def test_eventos_filtro_es_gratuito(self):
        response = self.client.get("/api/eventos/?es_gratuito=true")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_a.id])

    def test_eventos_filtros_combinados(self):
        url = (
            f"/api/eventos/?categoria={self.categoria_musica.id}&"
            "ciudad=barcelona&precio_max=15&es_gratuito=false"
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_c.id])

    def test_eventos_filtros_combinados_con_fecha_desde(self):
        url = (
            f"/api/eventos/?categoria={self.categoria_musica.id}&"
            "ciudad=barcelona&fecha_desde=2026-05-21"
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_c.id])

    def test_eventos_filtro_radio_km(self):
        # Centro aproximado de Barcelona; Girona debe quedar fuera con 20 km.
        response = self.client.get("/api/eventos/?lat=41.390205&lon=2.154007&radio_km=20")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})
        self.assertNotIn(self.evento_b.id, ids)

    def test_eventos_ordering_fecha_inicio(self):
        response = self.client.get("/api/eventos/?ordering=fecha_inicio")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_a.id, self.evento_b.id, self.evento_c.id])

    def test_eventos_ordering_precio_alias(self):
        response = self.client.get("/api/eventos/?ordering=precio_entrada")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_a.id, self.evento_c.id, self.evento_b.id])

    def test_evento_detail_ok(self):
        response = self.client.get(f"/api/eventos/{self.evento_b.id}/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["id"], self.evento_b.id)
        self.assertEqual(response.data["titulo"], "Concert Jazz")
        self.assertIsNotNone(response.data["ubicacion"])
        self.assertGreaterEqual(len(response.data["categorias"]), 1)
        self.assertIsNotNone(response.data["dataset"])
        self.assertEqual(response.data["dataset"]["external_id"], "ext-123")

    def test_evento_detail_404(self):
        response = self.client.get("/api/eventos/999999/")
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_eventos_mapa_campos_correctos(self):
        response = self.client.get("/api/eventos/mapa/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 3)
        sample = response.data[0]
        self.assertEqual(set(sample.keys()), {"id", "titulo", "lat", "lon", "imagen_url"})

    def test_eventos_mapa_bounding_box(self):
        # BBox que cubre Barcelona pero no Girona.
        response = self.client.get(
            "/api/eventos/mapa/?lat_min=41.30&lat_max=41.45&lon_min=2.00&lon_max=2.25"
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = [item["id"] for item in response.data]
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})
        self.assertNotIn(self.evento_b.id, ids)
