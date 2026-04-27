from datetime import date
from decimal import Decimal

from django.contrib.auth import get_user_model

from rest_framework import status
from rest_framework.authtoken.models import Token
from rest_framework.test import APITestCase

from events.models import Categoria, Evento, Ubicacion

User = get_user_model()


class _ExternalApiSetup(APITestCase):
    def setUp(self):
        # Service user + token
        self.service_user = User.objects.create_user(
            email="external@aplec.cat", password="securepassword123"
        )
        self.token = Token.objects.create(user=self.service_user)
        self.auth_header = {"HTTP_AUTHORIZATION": f"Token {self.token.key}"}

        # Location near Barcelona (41.3851, 2.1734)
        self.ubi_bcn = Ubicacion.objects.create(
            latitud="41.390205",
            longitud="2.154007",
            ciudad="Barcelona",
            comarca="Barcelones",
            venue="Palau de la Música",
        )
        # Location in Girona (~90 km from Barcelona)
        self.ubi_gir = Ubicacion.objects.create(
            latitud="41.979401",
            longitud="2.821426",
            ciudad="Girona",
            comarca="Girones",
        )
        cat = Categoria.objects.create(nombre="Música")

        self.evento_bcn = Evento.objects.create(
            titulo="Jazz Barcelona",
            descripcion="Concert",
            fecha_inicio=date(2026, 6, 1),
            fecha_fin=date(2026, 6, 1),
            precio_entrada=Decimal("10.00"),
            es_gratuito=False,
            modalidad="presencial",
            ubicacion=self.ubi_bcn,
            activo=True,
        )
        self.evento_bcn.categorias.add(cat)

        self.evento_gir = Evento.objects.create(
            titulo="Girona Festival",
            descripcion="Festival",
            fecha_inicio=date(2026, 7, 1),
            fecha_fin=date(2026, 7, 3),
            es_gratuito=True,
            ubicacion=self.ubi_gir,
            activo=True,
        )

        self.url = "/api/external/eventos/"


class AuthenticationTest(_ExternalApiSetup):
    def test_no_token_returns_401(self):
        response = self.client.get(self.url, {"lat": "41.3851", "lon": "2.1734"})
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_invalid_token_returns_401(self):
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734"},
            HTTP_AUTHORIZATION="Token invalidtoken123",
        )
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_valid_token_returns_200(self):
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734"},
            **self.auth_header,
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)


class ParameterValidationTest(_ExternalApiSetup):
    def test_missing_lat_returns_400(self):
        response = self.client.get(self.url, {"lon": "2.1734"}, **self.auth_header)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_missing_lon_returns_400(self):
        response = self.client.get(self.url, {"lat": "41.3851"}, **self.auth_header)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_invalid_lat_returns_400(self):
        response = self.client.get(
            self.url, {"lat": "notanumber", "lon": "2.1734"}, **self.auth_header
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_radio_km_defaults_to_10(self):
        # Barcelona event is ~1 km from centre, Girona is ~90 km away
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734"},
            **self.auth_header,
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        titles = [e["titulo"] for e in response.data["results"]]
        self.assertIn("Jazz Barcelona", titles)
        self.assertNotIn("Girona Festival", titles)


class GeoFilterTest(_ExternalApiSetup):
    def test_event_within_radius_is_returned(self):
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734", "radio_km": "20"},
            **self.auth_header,
        )
        titles = [e["titulo"] for e in response.data["results"]]
        self.assertIn("Jazz Barcelona", titles)

    def test_event_outside_radius_is_not_returned(self):
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734", "radio_km": "20"},
            **self.auth_header,
        )
        titles = [e["titulo"] for e in response.data["results"]]
        self.assertNotIn("Girona Festival", titles)

    def test_large_radius_returns_all_events(self):
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734", "radio_km": "200"},
            **self.auth_header,
        )
        titles = [e["titulo"] for e in response.data["results"]]
        self.assertIn("Jazz Barcelona", titles)
        self.assertIn("Girona Festival", titles)

    def test_distancia_km_present_and_reasonable(self):
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734", "radio_km": "20"},
            **self.auth_header,
        )
        event = response.data["results"][0]
        self.assertIn("distancia_km", event)
        self.assertLess(float(event["distancia_km"]), 20)


class ResponseShapeTest(_ExternalApiSetup):
    def _get_bcn_event(self):
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734", "radio_km": "20"},
            **self.auth_header,
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        return response.data["results"][0]

    def test_top_level_has_count_and_results(self):
        response = self.client.get(
            self.url,
            {"lat": "41.3851", "lon": "2.1734", "radio_km": "20"},
            **self.auth_header,
        )
        self.assertIn("count", response.data)
        self.assertIn("results", response.data)

    def test_event_has_all_expected_fields(self):
        event = self._get_bcn_event()
        expected_fields = {
            "id",
            "titulo",
            "descripcion",
            "fecha_inicio",
            "fecha_fin",
            "precio_entrada",
            "es_gratuito",
            "modalidad",
            "imagen_url",
            "url_web",
            "categorias",
            "ubicacion",
            "distancia_km",
        }
        self.assertEqual(set(event.keys()), expected_fields)

    def test_ubicacion_has_expected_fields(self):
        event = self._get_bcn_event()
        expected = {"latitud", "longitud", "ciudad", "comarca", "direccion", "venue"}
        self.assertEqual(set(event["ubicacion"].keys()), expected)

    def test_categorias_is_list_of_strings(self):
        event = self._get_bcn_event()
        self.assertIsInstance(event["categorias"], list)
        self.assertTrue(all(isinstance(c, str) for c in event["categorias"]))
