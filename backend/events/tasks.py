import logging

from celery import shared_task

from events.services.dataset_import import DatasetImportAPIError, run_import

logger = logging.getLogger(__name__)


@shared_task(bind=True, max_retries=3, default_retry_delay=300)
def sync_dataset_events(self):
    """
    Sincroniza eventos futuros del dataset oficial (Dades Obertes).
    Programada vía Celery Beat según EVENT_SYNC_INTERVAL_SECONDS.
    """
    try:
        result = run_import(solo_futuros=True)
    except DatasetImportAPIError as exc:
        logger.warning("Reintentando sync de dataset por error de API: %s", exc)
        raise self.retry(exc=exc) from exc

    summary = result.as_dict()
    logger.info(
        "Sync dataset completado: creados=%(creados)s saltados=%(saltados)s errores=%(errores)s",
        summary,
    )
    return summary
