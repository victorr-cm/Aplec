from unittest.mock import MagicMock, patch

import requests

from django.test import TestCase

from events.models import Categoria, Evento, EventoDataset
from events.services.dataset_import import DatasetImportAPIError, run_import


class DatasetImportServiceTest(TestCase):

    def setUp(self):
        Categoria.objects.get_or_create(nombre="Música")
        Categoria.objects.get_or_create(nombre="Altres")

        self.mock_data = [
            {
                "codi": "2026001",
                "denominaci": "Concierto Test",
                "data_inici": "2026-06-01T20:00:00.000",
                "data_fi": "2026-06-01T22:00:00.000",
                "tags_categor_es": "agenda:categories/concerts",
                "nom_organitzador": "Sala Apolo",
            },
        ]

    @patch("events.services.dataset_import.requests.get")
    def test_run_import_success(self, mock_get):
        mock_response = MagicMock()
        mock_response.json.return_value = self.mock_data
        mock_response.status_code = 200
        mock_get.return_value = mock_response

        result = run_import(limit=10)

        self.assertEqual(result.creados, 1)
        self.assertEqual(result.saltados, 0)
        self.assertEqual(result.errores, 0)
        self.assertEqual(Evento.objects.count(), 1)
        self.assertEqual(EventoDataset.objects.count(), 1)

    @patch("events.services.dataset_import.requests.get")
    def test_run_import_idempotency(self, mock_get):
        mock_response = MagicMock()
        mock_response.json.return_value = self.mock_data
        mock_get.return_value = mock_response

        first = run_import()
        second = run_import()

        self.assertEqual(first.creados, 1)
        self.assertEqual(second.creados, 0)
        self.assertEqual(second.saltados, 1)
        self.assertEqual(Evento.objects.count(), 1)

    @patch("events.services.dataset_import.requests.get")
    def test_run_import_api_error_raises(self, mock_get):
        mock_get.side_effect = requests.ConnectionError("timeout")

        with self.assertRaises(DatasetImportAPIError):
            run_import()

    @patch("events.services.dataset_import.requests.get")
    def test_solo_futuros_where_clause(self, mock_get):
        from datetime import datetime
        from zoneinfo import ZoneInfo

        mock_response = MagicMock()
        mock_response.json.return_value = []
        mock_get.return_value = mock_response

        fixed_now = datetime(2026, 5, 19, 12, 0, tzinfo=ZoneInfo("Europe/Madrid"))
        with patch("events.services.dataset_import.timezone.now", return_value=fixed_now):
            run_import(solo_futuros=True)

        _args, kwargs = mock_get.call_args
        params = kwargs.get("params", {})
        self.assertIn("data_inici >= '2026-05-19T00:00:00'", params.get("$where", ""))
