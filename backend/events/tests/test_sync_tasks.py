from unittest.mock import patch

from django.test import TestCase

from events.services.dataset_import import ImportResult
from events.tasks import sync_dataset_events


class SyncDatasetEventsTaskTest(TestCase):

    @patch("events.tasks.run_import")
    def test_sync_calls_run_import_with_solo_futuros(self, mock_run_import):
        mock_run_import.return_value = ImportResult(creados=2, saltados=5, errores=0)

        result = sync_dataset_events()

        mock_run_import.assert_called_once_with(solo_futuros=True)
        self.assertEqual(result, {"creados": 2, "saltados": 5, "errores": 0})
