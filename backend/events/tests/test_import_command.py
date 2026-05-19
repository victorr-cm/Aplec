from datetime import datetime
from io import StringIO
from unittest.mock import MagicMock, patch
from zoneinfo import ZoneInfo

from django.core.management import call_command
from django.test import TestCase

from events.models import Categoria, Evento, EventoDataset


class ImportCommandTest(TestCase):

    def setUp(self):
        # Aseguramos que existan las categorías para el mapeo
        Categoria.objects.get_or_create(nombre="Música")
        Categoria.objects.get_or_create(nombre="Teatre")
        Categoria.objects.get_or_create(nombre="Altres")

        # Patch out the AirTrack import so these tests stay focused on the
        # Dades Obertes logic and don't make real HTTP calls to AirTrack.
        self._air_track_patcher = patch(
            "events.management.commands.importar_dades_obertes.importar_eventos_air_track",
            return_value={"creados": 0, "actualizados": 0, "errores": 0},
        )
        self._mock_air_track = self._air_track_patcher.start()

        self.mock_data = [
            {
                "codi": "2026001",
                "denominaci": "Concierto Test",
                "descripci": "Descripción del concierto",
                "data_inici": "2026-06-01T20:00:00.000",
                "data_fi": "2026-06-01T22:00:00.000",
                "gratuita": "Si",
                "permanent": "No",
                "destacada": "Si",
                "imatges": "/img/test.jpg",
                "tags_categor_es": "agenda:categories/concerts",
                "nom_organitzador": "Sala Apolo",
                "email_organitzador": "info@apolo.com",
            },
            {
                "codi": "2026002",
                "denominaci": "Obra de Teatro",
                "data_inici": "2026-07-01T19:00:00.000",
                "tags_categor_es": "agenda:categories/teatre",
                "nom_organitzador": "Teatre Nacional",
            },
        ]

    def tearDown(self):
        self._air_track_patcher.stop()

    @patch("events.services.dataset_import.requests.get")
    def test_import_success(self, mock_get):
        # Mock de la respuesta de la API
        mock_response = MagicMock()
        mock_response.json.return_value = self.mock_data
        mock_response.status_code = 200
        mock_get.return_value = mock_response

        out = StringIO()
        call_command("importar_dades_obertes", limit=10, stdout=out)

        # Verificar que se crearon los eventos
        self.assertEqual(Evento.objects.count(), 2)
        self.assertEqual(EventoDataset.objects.count(), 2)

        # Verificar detalles del primer evento
        evento = Evento.objects.get(titulo="Concierto Test")
        self.assertTrue(evento.es_gratuito)
        self.assertTrue(evento.es_destacada)
        self.assertEqual(evento.imagen_url, "https://agenda.cultura.gencat.cat/img/test.jpg")
        self.assertEqual(evento.categorias.first().nombre, "Música")
        self.assertEqual(evento.ubicacion.venue, "Sala Apolo")

        # Verificar EventoDataset
        dataset = EventoDataset.objects.get(external_id="2026001")
        self.assertEqual(dataset.evento, evento)

    @patch("events.services.dataset_import.requests.get")
    def test_idempotency_skip_duplicates(self, mock_get):
        # Importar primero
        mock_response = MagicMock()
        mock_response.json.return_value = [self.mock_data[0]]
        mock_response.status_code = 200
        mock_get.return_value = mock_response

        call_command("importar_dades_obertes")
        self.assertEqual(Evento.objects.count(), 1)

        # Intentar importar lo mismo otra vez
        out = StringIO()
        call_command("importar_dades_obertes", stdout=out)

        self.assertEqual(Evento.objects.count(), 1)
        self.assertIn("Saltados (ya existían): 1", out.getvalue())

    @patch("events.services.dataset_import.requests.get")
    def test_incomplete_data_handling(self, mock_get):
        # Registro sin denominaci y sin tags
        incomplete_data = [{"codi": "MISSING_FIELDS", "data_inici": "2026-01-01T00:00:00"}]
        mock_response = MagicMock()
        mock_response.json.return_value = incomplete_data
        mock_get.return_value = mock_response

        call_command("importar_dades_obertes")

        evento = Evento.objects.get(dataset__external_id="MISSING_FIELDS")
        self.assertEqual(evento.titulo, "Sin título")
        self.assertEqual(evento.categorias.first().nombre, "Altres")

    @patch("events.services.dataset_import.requests.get")
    def test_limit_flag(self, mock_get):
        mock_response = MagicMock()
        mock_response.json.return_value = self.mock_data
        mock_get.return_value = mock_response

        call_command("importar_dades_obertes", limit=1)
        self.assertEqual(Evento.objects.count(), 1)

    @patch("events.services.dataset_import.requests.get")
    def test_desde_flag_params(self, mock_get):
        mock_response = MagicMock()
        mock_response.json.return_value = []
        mock_get.return_value = mock_response

        call_command("importar_dades_obertes", desde="2026-10-10")

        # Verificar que el $where en el request incluye la fecha
        _args, kwargs = mock_get.call_args
        params = kwargs.get("params", {})
        self.assertIn("data_inici >= '2026-10-10T00:00:00'", params.get("$where", ""))

    @patch("events.services.dataset_import.requests.get")
    def test_solo_activos_flag_params(self, mock_get):
        mock_response = MagicMock()
        mock_response.json.return_value = []
        mock_get.return_value = mock_response

        call_command("importar_dades_obertes", solo_activos=True)

        _args, kwargs = mock_get.call_args
        params = kwargs.get("params", {})
        where = params.get("$where", "")
        self.assertIn("data_fi >= '", where)
        self.assertIn("OR (data_fi IS NULL AND data_inici >= '", where)

    @patch("events.services.dataset_import.requests.get")
    @patch.dict("os.environ", {"SOCRATA_APP_TOKEN": "token-del-env"})
    def test_token_from_env_header(self, mock_get):
        mock_response = MagicMock()
        mock_response.json.return_value = []
        mock_get.return_value = mock_response

        call_command("importar_dades_obertes")

        # Verificar que se envió el header X-App-Token desde el entorno
        _args, kwargs = mock_get.call_args
        headers = kwargs.get("headers", {})
        self.assertEqual(headers.get("X-App-Token"), "token-del-env")

    @patch("events.services.dataset_import.requests.get")
    def test_solo_futuros_flag_params(self, mock_get):
        mock_response = MagicMock()
        mock_response.json.return_value = []
        mock_get.return_value = mock_response

        fixed_now = datetime(2026, 5, 19, 12, 0, tzinfo=ZoneInfo("Europe/Madrid"))
        with patch("events.services.dataset_import.timezone.now", return_value=fixed_now):
            call_command("importar_dades_obertes", solo_futuros=True)

        _args, kwargs = mock_get.call_args
        params = kwargs.get("params", {})
        self.assertIn("data_inici >= '2026-05-19T00:00:00'", params.get("$where", ""))

    def test_boolean_parsing(self):
        from events.services import dataset_import as svc

        self.assertTrue(svc._parse_bool("Si"))
        self.assertTrue(svc._parse_bool("Sí"))
        self.assertTrue(svc._parse_bool("true"))
        self.assertFalse(svc._parse_bool("No"))
        self.assertFalse(svc._parse_bool(None))

    def test_price_parsing(self):
        from events.services import dataset_import as svc

        self.assertEqual(svc._parse_price("Entrada: 15,50 €"), 15.5)
        self.assertEqual(svc._parse_price("Precio 20 euros"), 20.0)
        self.assertEqual(svc._parse_price("Gratis"), None)

    def test_image_url_construction(self):
        from events.services import dataset_import as svc

        self.assertEqual(
            svc._parse_image("/content/img.png"),
            "https://agenda.cultura.gencat.cat/content/img.png",
        )
        self.assertEqual(svc._parse_image("http://other.com/a.jpg"), "http://other.com/a.jpg")

    @patch("events.services.dataset_import.requests.get")
    def test_category_mapping(self, mock_get):
        # Test con un tag no mapeado explícitamente -> Altres
        mock_data = [
            {
                "codi": "CAT_TEST",
                "denominaci": "Catego Test",
                "tags_categor_es": "agenda:categories/inventada",
                "data_inici": "2026-01-01T00:00:00",
            }
        ]
        mock_response = MagicMock()
        mock_response.json.return_value = mock_data
        mock_get.return_value = mock_response

        call_command("importar_dades_obertes")
        evento = Evento.objects.get(dataset__external_id="CAT_TEST")
        self.assertEqual(evento.categorias.first().nombre, "Altres")
