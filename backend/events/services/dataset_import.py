import logging
import os
import re
from dataclasses import dataclass

import requests

from django.db import transaction
from django.utils import timezone
from django.utils.dateparse import parse_date

from events.models import Categoria, Evento, EventoDataset, Ubicacion

logger = logging.getLogger(__name__)

BASE_URL = "https://analisi.transparenciacatalunya.cat/resource/rhpv-yr4f.json"
IMAGE_BASE_URL = "https://agenda.cultura.gencat.cat"

CATEGORY_MAPPING = {
    "agenda:categories/concerts": "Música",
    "agenda:categories/festivals": "Música",
    "agenda:categories/teatre": "Teatre",
    "agenda:categories/dansa": "Dansa",
    "agenda:categories/cinema": "Cinema",
    "agenda:categories/exposicions": "Exposicions",
    "agenda:categories/rutes-i-visites": "Museus i patrimoni",
    "agenda:categories/festes": "Tradicions i cultura popular",
    "agenda:categories/fires-i-mercats": "Tradicions i cultura popular",
    "agenda:categories/activitats-virtuals": "Altres",
    "agenda:categories/infantil": "Infantil i familiar",
    "agenda:categories/conferencies": "Literatura",
}


class DatasetImportAPIError(Exception):
    """Error de red o HTTP al consultar la API de Dades Obertes."""


@dataclass
class ImportResult:
    creados: int = 0
    saltados: int = 0
    errores: int = 0

    def as_dict(self):
        return {
            "creados": self.creados,
            "saltados": self.saltados,
            "errores": self.errores,
        }


def run_import(
    *,
    limit=None,
    desde=None,
    solo_activos=False,
    solo_futuros=False,
    on_page=None,
    on_item_error=None,
):
    """
    Importa eventos del dataset de la Generalitat.

    Returns:
        ImportResult con contadores de la ejecución.

    Raises:
        DatasetImportAPIError: si falla la petición HTTP a la API.
    """
    categorias_db = {c.nombre: c for c in Categoria.objects.all()}
    result = ImportResult()

    for page in _paginar_api(
        desde=desde,
        solo_activos=solo_activos,
        solo_futuros=solo_futuros,
        on_page=on_page,
    ):
        for item in page:
            if limit is not None and result.creados >= limit:
                return result
            outcome = _procesar_item(item, categorias_db, on_item_error=on_item_error)
            if outcome == "creado":
                result.creados += 1
            elif outcome == "saltado":
                result.saltados += 1
            else:
                result.errores += 1

        if limit is not None and result.creados >= limit:
            break

    return result


def _paginar_api(*, desde, solo_activos, solo_futuros, on_page=None):
    offset = 0
    limit_page = 1000
    while True:
        data = _fetch_page(
            offset=offset,
            limit_page=limit_page,
            desde=desde,
            solo_activos=solo_activos,
            solo_futuros=solo_futuros,
        )
        if not data:
            break
        if on_page:
            on_page(offset)
        yield data
        if len(data) < limit_page:
            break
        offset += limit_page


def _fetch_page(*, offset, limit_page, desde, solo_activos, solo_futuros):
    params = {
        "$limit": limit_page,
        "$offset": offset,
        "$order": "data_inici DESC",
    }
    where_clauses = _build_where_clauses(
        desde=desde,
        solo_activos=solo_activos,
        solo_futuros=solo_futuros,
    )
    if where_clauses:
        params["$where"] = " AND ".join(where_clauses)

    headers = {}
    token = (os.environ.get("SOCRATA_APP_TOKEN") or "").strip()
    if token:
        headers["X-App-Token"] = token

    try:
        response = requests.get(BASE_URL, params=params, headers=headers, timeout=30)
        response.raise_for_status()
        return response.json()
    except requests.RequestException as e:
        logger.exception("Error en la petición API de Dades Obertes: %s", e)
        raise DatasetImportAPIError(str(e)) from e


def _build_where_clauses(*, desde, solo_activos, solo_futuros):
    clauses = []
    if desde:
        clauses.append(f"data_inici >= '{desde}T00:00:00'")
    if solo_futuros:
        today_str = timezone.now().date().isoformat()
        clauses.append(f"data_inici >= '{today_str}T00:00:00'")
    if solo_activos:
        today_str = timezone.now().date().isoformat()
        clauses.append(
            f"(data_fi >= '{today_str}T00:00:00' OR "
            f"(data_fi IS NULL AND data_inici >= '{today_str}T00:00:00'))"
        )
    return clauses


def _procesar_item(item, categorias_db, on_item_error=None):
    external_id = item.get("codi")
    if not external_id:
        return "saltado"
    if EventoDataset.objects.filter(external_id=external_id).exists():
        return "saltado"

    try:
        with transaction.atomic():
            ubicacion = _crear_ubicacion(item)
            evento = _crear_evento(item, ubicacion)
            EventoDataset.objects.create(
                evento=evento,
                external_id=external_id,
                url_original=item.get("url_organitzador"),
                raw_data=item,
            )
            _asignar_categorias(evento, item, categorias_db)
        return "creado"
    except Exception as e:
        msg = f"Error procesando {external_id}: {e}"
        logger.warning(msg)
        if on_item_error:
            on_item_error(msg)
        return "error"


def _parse_bool(value, true_values=("Sí", "Si", "true", "True")):
    return value in true_values if value else False


def _parse_price(text):
    if not text:
        return None
    match = re.search(r"(\d+([.,]\d+)?)", text)
    if match:
        price_str = match.group(1).replace(",", ".")
        try:
            return float(price_str)
        except ValueError:
            return None
    return None


def _parse_image(text):
    if not text:
        return None
    first_img = text.split(",")[0].strip()
    if not first_img:
        return None
    if first_img.startswith("http"):
        return first_img
    return f"{IMAGE_BASE_URL}{first_img}"


def _crear_ubicacion(item):
    comarca, ciudad = _parse_comarca(item.get("comarca_i_municipi", ""))
    latitud = item.get("latitud")
    longitud = item.get("longitud")
    from events.utils.comarcas import actualizar_comarca_desde_coordenadas

    ubicacion = Ubicacion.objects.create(
        venue=item.get("nom_organitzador") or "",
        email=item.get("email_organitzador") or None,
        telefono=item.get("tel_fon_organitzador") or "",
        ciudad=ciudad or "",
        direccion=item.get("adre_a") or "",
        codigo_postal=item.get("codi_postal") or "",
        comarca=comarca or "",
        latitud=latitud if latitud else None,
        longitud=longitud if longitud else None,
    )
    actualizar_comarca_desde_coordenadas(ubicacion)
    return ubicacion


def _parse_comarca(comarca_municipi):
    if not comarca_municipi:
        return None, None
    parts = comarca_municipi.split("/")
    comarca = parts[0].strip()
    ciudad = parts[1].strip() if len(parts) > 1 else parts[0].strip()
    return comarca, ciudad


def _crear_evento(item, ubicacion):
    return Evento.objects.create(
        titulo=item.get("denominaci", "Sin título"),
        subtitulo=item.get("subt_tol") or "",
        descripcion=item.get("descripcio") or item.get("descripci", ""),
        fecha_inicio=parse_date(item.get("data_inici", "")[:10]),
        fecha_fin=parse_date(item.get("data_fi", "")[:10]),
        fecha_fin_aproximada=_parse_bool(item.get("data_fi_aproximada")),
        horario=item.get("horari") or "",
        es_gratuito=_parse_bool(item.get("gratuita")),
        es_permanente=_parse_bool(item.get("permanent")),
        ocultar_fechas=_parse_bool(item.get("ocultarpermanent") or item.get("amagar_dates")),
        modalidad=item.get("modalitat") or "",
        es_destacada=_parse_bool(item.get("destacada")),
        precio_entrada=_parse_price(item.get("entrades")),
        url_entrades=item.get("linkbotoentrades"),
        nom_boto_entrades=item.get("nombotoentrades") or "",
        url_web=(item.get("enlla_os", "").split(",")[0].strip() if item.get("enlla_os") else None),
        url_activitat=item.get("urlactivitat"),
        imagen_url=_parse_image(item.get("imatges")),
        imagen_app_url=_parse_image(item.get("imgapp")),
        video_url=(item.get("v_deos", "").split(",")[0].strip() if item.get("v_deos") else None),
        ubicacion=ubicacion,
    )


def _asignar_categorias(evento, item, categorias_db):
    tags_str = item.get("tags_categor_es", "")
    if tags_str:
        mapped_slugs = {
            CATEGORY_MAPPING[tag.strip()]
            for tag in tags_str.split(",")
            if tag.strip() in CATEGORY_MAPPING
        } or {"Altres"}
    else:
        mapped_slugs = {"Altres"}

    for cat_nombre in mapped_slugs:
        if cat_nombre in categorias_db:
            evento.categorias.add(categorias_db[cat_nombre])
