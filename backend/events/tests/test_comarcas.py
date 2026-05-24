from datetime import date

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.test import TestCase
from django.urls import reverse
from django.utils import timezone

from rest_framework import status
from rest_framework.test import APITestCase

from events.constants import COMARCAS_CATALUNYA
from events.models import Asistencia, Evento, Ubicacion
from events.utils.comarcas import (
    comarca_canonica_de_ubicacion,
    es_comarca_valida,
    resolve_comarca,
    resolve_comarca_desde_ubicacion,
)

# Coordenadas verificadas contra el GeoJSON + polígonos manuales (Moianès, Lluçanès).
COMARCAS_MUESTRAS_GPS = [
    ("Barcelonès", 41.3851, 2.1734),
    ("Gironès", 41.9794, 2.8214),
    ("Moianès", 41.547, 1.843),
    ("Lluçanès", 42.01, 2.03),
    ("Tarragonès", 41.1189, 1.2445),
    ("Val d'Aran", 42.703, 0.794),
    ("Segrià", 41.617, 0.620),
    ("Alt Empordà", 42.268, 2.961),
]

PUNTOS_FUERA_CATALUNYA = [
    ("Madrid", 40.4168, -3.7038),
    ("París", 48.8566, 2.3522),
]


class ComarcaCoordenadasTest(TestCase):
    def test_resolve_comarca_muestras_representativas(self):
        for esperada, lat, lon in COMARCAS_MUESTRAS_GPS:
            with self.subTest(comarca=esperada, lat=lat, lon=lon):
                self.assertEqual(resolve_comarca(lat, lon), esperada)
                self.assertTrue(es_comarca_valida(lat, lon))

    def test_puntos_fuera_de_catalunya(self):
        for nombre, lat, lon in PUNTOS_FUERA_CATALUNYA:
            with self.subTest(lugar=nombre):
                self.assertIsNone(resolve_comarca(lat, lon))
                self.assertFalse(es_comarca_valida(lat, lon))

    def test_resolve_desde_ubicacion(self):
        ubi = Ubicacion.objects.create(latitud="41.3851", longitud="2.1734", ciudad="Barcelona")
        self.assertEqual(resolve_comarca_desde_ubicacion(ubi), "Barcelonès")

    def test_ubicacion_sin_coordenadas(self):
        ubi = Ubicacion.objects.create(ciudad="Sin GPS")
        self.assertIsNone(resolve_comarca_desde_ubicacion(ubi))

    def test_comarca_canonica_prioriza_coordenadas_sobre_texto(self):
        ubi = Ubicacion.objects.create(
            latitud="41.390205",
            longitud="2.154007",
            comarca="Texto incorrecto",
        )
        self.assertEqual(comarca_canonica_de_ubicacion(ubi), "Barcelonès")

    def test_signal_guarda_comarca_al_completar_asistencia(self):
        ubi = Ubicacion.objects.create(
            latitud="41.390205",
            longitud="2.154007",
            comarca="",
        )
        evento = Evento.objects.create(
            titulo="Test",
            descripcion="Test",
            modalidad="popular",
            ubicacion=ubi,
            fecha_inicio=date(2026, 6, 1),
            activo=True,
        )
        user = get_user_model().objects.create_user(
            email="comarca@test.com",
            username="comarcauser",
            password="pass",
        )
        Asistencia.objects.create(user=user, evento=evento, status="completada")
        ubi.refresh_from_db()
        self.assertEqual(ubi.comarca, "Barcelonès")


class ComarcaAlbumProgressAPITest(APITestCase):
    def setUp(self):
        cache.clear()
        User = get_user_model()
        self.user = User.objects.create_user(
            email="album@test.com",
            username="albumuser",
            password="pass",
        )
        self.ubi = Ubicacion.objects.create(
            latitud="41.390205",
            longitud="2.154007",
            comarca="",
        )
        self.evento = Evento.objects.create(
            titulo="Festa",
            descripcion="Test",
            modalidad="popular",
            ubicacion=self.ubi,
            fecha_inicio=date(2026, 6, 1),
            activo=True,
        )
        Asistencia.objects.create(user=self.user, evento=self.evento, status="completada")

    def test_me_comarcas_devuelve_las_43_comarcas(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/usuarios/me/comarcas/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data["comarcas"]), len(COMARCAS_CATALUNYA))
        nombres = {c["nombre"] for c in response.data["comarcas"]}
        self.assertEqual(nombres, set(COMARCAS_CATALUNYA))

    def test_me_comarcas_girona_tras_asistencia(self):
        ubi_gir = Ubicacion.objects.create(latitud="41.9794", longitud="2.8214", comarca="")
        evento_gir = Evento.objects.create(
            titulo="Concert Girona",
            descripcion="Test",
            modalidad="popular",
            ubicacion=ubi_gir,
            fecha_inicio=date(2026, 6, 2),
            activo=True,
        )
        Asistencia.objects.create(user=self.user, evento=evento_gir, status="completada")

        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/usuarios/me/comarcas/")
        girones = next(c for c in response.data["comarcas"] if c["nombre"] == "Gironès")
        self.assertTrue(girones["desbloqueada"])

    def test_me_comarcas_desbloquea_barcelones_por_coordenadas(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/usuarios/me/comarcas/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        barcelones = next(c for c in response.data["comarcas"] if c["nombre"] == "Barcelonès")
        self.assertTrue(barcelones["desbloqueada"])
        self.assertIsNotNone(barcelones["fecha_descubrimiento"])


class ComarcaCoordenadasAPITest(APITestCase):
    def setUp(self):
        cache.clear()
        self.ubicacion_bcn = Ubicacion.objects.create(
            latitud="41.390205",
            longitud="2.154007",
            ciudad="Barcelona",
        )
        self.ubicacion_madrid = Ubicacion.objects.create(
            latitud="40.4168",
            longitud="-3.7038",
            ciudad="Madrid",
        )
        self.evento_bcn = Evento.objects.create(
            titulo="Evento BCN",
            descripcion="Test",
            modalidad="popular",
            ubicacion=self.ubicacion_bcn,
            fecha_inicio=date(2026, 6, 1),
            activo=True,
        )
        self.evento_madrid = Evento.objects.create(
            titulo="Evento Madrid",
            descripcion="Test",
            modalidad="popular",
            ubicacion=self.ubicacion_madrid,
            fecha_inicio=date(2026, 6, 1),
            activo=True,
        )

    def test_geo_comarca_muestras(self):
        url = reverse("geo-comarca")
        for esperada, lat, lon in COMARCAS_MUESTRAS_GPS:
            with self.subTest(comarca=esperada):
                response = self.client.get(url, {"lat": lat, "lon": lon})
                self.assertEqual(response.status_code, status.HTTP_200_OK)
                self.assertEqual(response.data["comarca"], esperada)
                self.assertTrue(response.data["es_comarca_valida"])

    def test_geo_comarca_fuera_de_catalunya(self):
        url = reverse("geo-comarca")
        response = self.client.get(url, {"lat": 40.4168, "lon": -3.7038})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIsNone(response.data["comarca"])
        self.assertFalse(response.data["es_comarca_valida"])

    def test_geo_comarca_sin_parametros(self):
        url = reverse("geo-comarca")
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_evento_comarca_endpoint(self):
        url = reverse("evento-comarca", kwargs={"id": self.evento_bcn.id})
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["comarca"], "Barcelonès")
        self.assertTrue(response.data["es_comarca_valida"])

    def test_filtrar_eventos_es_comarca_valida(self):
        url = reverse("eventos-list")
        response = self.client.get(url, {"es_comarca_valida": "true"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item["id"] for item in response.data["results"]}
        self.assertIn(self.evento_bcn.id, ids)
        self.assertNotIn(self.evento_madrid.id, ids)
        for item in response.data["results"]:
            self.assertTrue(item["ubicacion"]["es_comarca_valida"])

    def test_filtrar_eventos_por_comarca_detectada(self):
        ubi_gir = Ubicacion.objects.create(latitud="41.9794", longitud="2.8214")
        evento_gir = Evento.objects.create(
            titulo="Evento Girona",
            descripcion="Test",
            modalidad="popular",
            ubicacion=ubi_gir,
            fecha_inicio=date(2026, 6, 1),
            activo=True,
        )
        url = reverse("eventos-list")
        response = self.client.get(url, {"comarca_detectada": "Gironès"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item["id"] for item in response.data["results"]}
        self.assertIn(evento_gir.id, ids)
        self.assertNotIn(self.evento_bcn.id, ids)
        self.assertNotIn(self.evento_madrid.id, ids)

    def test_checkin_devuelve_comarca(self):
        user = get_user_model().objects.create_user(
            email="checkin@test.com",
            username="checkinuser",
            password="pass",
        )
        self.evento_bcn.fecha_inicio = timezone.now().date()
        self.evento_bcn.fecha_fin = timezone.now().date()
        self.evento_bcn.save()

        self.client.force_authenticate(user=user)
        url = reverse("checkin-gps", kwargs={"pk": self.evento_bcn.id})
        response = self.client.post(
            url,
            {"latitude": 41.390205, "longitude": 2.154007},
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["comarca"], "Barcelonès")
        self.assertTrue(response.data["es_comarca_valida"])
