from io import StringIO
from unittest.mock import MagicMock, patch

from django.test import TestCase, override_settings

from events.models import Categoria, Evento, EventoDataset
from events.services.air_track_client import importar_eventos_air_track

AIR_TRACK_SETTINGS = {
    "AIR_TRACK_API_URL": "http://fake.example.com/api/external/events",
    "AIR_TRACK_API_KEY": "test-key",
}

MOCK_RESPONSE = {
    "success": True,
    "origin": "AirTrack",
    "totalEvents": 1,
    "events": [
        {
            "titol": "Ruta del Montseny",
            "creador": "usuaritest",
            "descripcio": "Ruta circular pel Montseny",
            "ubicacio": "Montseny",
            "dates": {
                "inici": "2026-06-01T08:00:00.000Z",
                "trobada": "2026-06-01T14:00:00.000Z",
            },
            "coordenadesInici": {"lat": 41.7731, "lng": 2.4358},
            "coordenadesFi": {"lat": 41.7731, "lng": 2.4358},
            "distancia": 15000.0,
            "imatge": "https://example.com/img.jpg",
            "valoracio": "SenseDades",
        }
    ],
}


def _mock_get(response_data):
    mock_resp = MagicMock()
    mock_resp.raise_for_status.return_value = None
    mock_resp.json.return_value = response_data
    return mock_resp


@override_settings(**AIR_TRACK_SETTINGS)
class AirTrackClientTest(TestCase):

    @patch("events.services.air_track_client.requests.get")
    def test_crea_evento_nuevo(self, mock_get):
        mock_get.return_value = _mock_get(MOCK_RESPONSE)
        result = importar_eventos_air_track()

        self.assertEqual(result["creados"], 1)
        self.assertEqual(result["actualizados"], 0)
        self.assertEqual(result["errores"], 0)

        evento = Evento.objects.get(tipo="air_track")
        self.assertEqual(evento.titulo, "Ruta del Montseny")
        self.assertEqual(evento.descripcion, "Ruta circular pel Montseny")
        self.assertEqual(evento.imagen_url, "https://example.com/img.jpg")
        self.assertEqual(evento.horario, "Distància: 15.0 km")
        self.assertTrue(evento.es_gratuito)
        self.assertTrue(evento.activo)
        self.assertEqual(str(evento.fecha_inicio), "2026-06-01")
        self.assertEqual(str(evento.fecha_fin), "2026-06-01")

        self.assertEqual(EventoDataset.objects.count(), 1)
        cat = Categoria.objects.get(nombre="Natura i esport")
        self.assertIn(cat, evento.categorias.all())

    @patch("events.services.air_track_client.requests.get")
    def test_actualiza_evento_existente(self, mock_get):
        mock_get.return_value = _mock_get(MOCK_RESPONSE)
        importar_eventos_air_track()
        self.assertEqual(Evento.objects.filter(tipo="air_track").count(), 1)

        updated_response_data = {
            **MOCK_RESPONSE,
            "events": [
                {
                    **MOCK_RESPONSE["events"][0],
                    "descripcio": "Descripció actualitzada",
                    "distancia": 20000.0,
                }
            ],
        }
        mock_get.return_value = _mock_get(updated_response_data)

        result = importar_eventos_air_track()

        self.assertEqual(result["creados"], 0)
        self.assertEqual(result["actualizados"], 1)
        self.assertEqual(Evento.objects.filter(tipo="air_track").count(), 1)
        self.assertEqual(EventoDataset.objects.count(), 1)

        evento = Evento.objects.get(tipo="air_track")
        self.assertEqual(evento.descripcion, "Descripció actualitzada")
        self.assertEqual(evento.horario, "Distància: 20.0 km")

    @patch("events.services.air_track_client.requests.get")
    def test_fallo_http_no_rompe_flujo(self, mock_get):
        import requests as req

        mock_get.side_effect = req.exceptions.ConnectionError("refused")

        out = StringIO()
        result = importar_eventos_air_track(stdout=out)

        self.assertEqual(result, {"creados": 0, "actualizados": 0, "errores": 1})
        self.assertEqual(Evento.objects.filter(tipo="air_track").count(), 0)
        self.assertIn("connection error", out.getvalue())

    @override_settings(AIR_TRACK_API_URL="")
    def test_url_no_configurada_no_hace_nada(self):
        out = StringIO()
        result = importar_eventos_air_track(stdout=out)

        self.assertEqual(result, {"creados": 0, "actualizados": 0, "errores": 0})
        self.assertEqual(Evento.objects.filter(tipo="air_track").count(), 0)
        self.assertIn("not configured", out.getvalue())
