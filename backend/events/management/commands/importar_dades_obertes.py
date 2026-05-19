import os
import re

import requests

from django.core.management.base import BaseCommand
from django.db import transaction
from django.utils import timezone
from django.utils.dateparse import parse_date

from events.models import Categoria, Evento, EventoDataset, Ubicacion
from events.services.air_track_client import importar_eventos_air_track


class Command(BaseCommand):
    help = "Importa eventos del dataset de la Generalitat (Dades Obertes)"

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

    def add_arguments(self, parser):
        parser.add_argument(
            "--limit",
            type=int,
            default=None,
            help="Limitar el numero de registros a importar (util en desarrollo)",
        )
        parser.add_argument(
            "--desde",
            type=str,
            default=None,
            help="Importar eventos con fecha_inicio >= esta fecha (YYYY-MM-DD)",
        )
        parser.add_argument(
            "--solo-activos",
            action="store_true",
            help="Importar solo eventos que no hayan finalizado (fecha_fin >= hoy)",
        )

    def _parse_bool(self, value, true_values=("Sí", "Si", "true", "True")):
        return value in true_values if value else False

    def _parse_price(self, text):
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

    def _parse_image(self, text):
        if not text:
            return None
        first_img = text.split(",")[0].strip()
        if not first_img:
            return None
        if first_img.startswith("http"):
            return first_img
        return f"{self.IMAGE_BASE_URL}{first_img}"

    def handle(self, *args, **options):
        categorias_db = {c.nombre: c for c in Categoria.objects.all()}
        limit_total = options.get("limit")
        creados, saltados, errores = 0, 0, 0

        self.stdout.write(
            self.style.SUCCESS("Iniciando importación desde la API de Dades Obertes...")
        )

        for page in self._paginar_api(options):
            for item in page:
                if limit_total and creados >= limit_total:
                    break
                resultado = self._procesar_item(item, categorias_db)
                if resultado == "creado":
                    creados += 1
                elif resultado == "saltado":
                    saltados += 1
                else:
                    errores += 1

            if limit_total and creados >= limit_total:
                break

        self.stdout.write(
            self.style.SUCCESS(
                f"\nImportación completada:\n"
                f"- Creados: {creados}\n"
                f"- Saltados (ya existían): {saltados}\n"
                f"- Errores: {errores}"
            )
        )

        self.stdout.write(self.style.SUCCESS("\nImportando eventos de AirTrack..."))
        air_track = importar_eventos_air_track(stdout=self.stdout)
        self.stdout.write(
            self.style.SUCCESS(
                f"AirTrack completado:\n"
                f"- Creados: {air_track['creados']}\n"
                f"- Actualizados: {air_track['actualizados']}\n"
                f"- Errores: {air_track['errores']}"
            )
        )

    def _paginar_api(self, options):
        offset = 0
        limit_page = 1000
        while True:
            data = self._fetch_page(options, offset, limit_page)
            if not data:
                break
            yield data
            if len(data) < limit_page:
                break
            offset += limit_page
            self.stdout.write(f"Procesando página... offset {offset}")

    def _fetch_page(self, options, offset, limit_page):
        params = {
            "$limit": limit_page,
            "$offset": offset,
            "$order": "data_inici DESC",
        }
        where_clauses = self._build_where_clauses(options)
        if where_clauses:
            params["$where"] = " AND ".join(where_clauses)

        headers = {}
        token = os.environ.get("SOCRATA_APP_TOKEN")
        if token:
            headers["X-App-Token"] = token

        try:
            response = requests.get(self.BASE_URL, params=params, headers=headers, timeout=30)
            response.raise_for_status()
            return response.json()
        except Exception as e:
            self.stdout.write(self.style.ERROR(f"Error en la petición API: {e}"))
            return []

    def _build_where_clauses(self, options):
        clauses = []
        desde_fecha = options.get("desde")
        if desde_fecha:
            clauses.append(f"data_inici >= '{desde_fecha}T00:00:00'")
        if options.get("solo_activos"):
            today_str = timezone.now().date().isoformat()
            clauses.append(
                f"(data_fi >= '{today_str}T00:00:00' OR "
                f"(data_fi IS NULL AND data_inici >= '{today_str}T00:00:00'))"
            )
        return clauses

    def _procesar_item(self, item, categorias_db):
        external_id = item.get("codi")
        if not external_id:
            return "saltado"
        if EventoDataset.objects.filter(external_id=external_id).exists():
            return "saltado"

        try:
            with transaction.atomic():
                ubicacion = self._crear_ubicacion(item)
                evento = self._crear_evento(item, ubicacion)
                EventoDataset.objects.create(
                    evento=evento,
                    external_id=external_id,
                    url_original=item.get("url_organitzador"),
                    raw_data=item,
                )
                self._asignar_categorias(evento, item, categorias_db)
            return "creado"
        except Exception as e:
            self.stdout.write(self.style.WARNING(f"Error procesando {external_id}: {e}"))
            return "error"

    def _crear_ubicacion(self, item):
        comarca, ciudad = self._parse_comarca(item.get("comarca_i_municipi", ""))
        latitud = item.get("latitud")
        longitud = item.get("longitud")
        from events.utils.comarcas import actualizar_comarca_desde_coordenadas

        ubicacion = Ubicacion.objects.create(
            venue=item.get("nom_organitzador") or "",
            email=item.get("email_organitzador") or None,  # EmailField sí acepta null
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

    def _parse_comarca(self, comarca_municipi):
        if not comarca_municipi:
            return None, None
        parts = comarca_municipi.split("/")
        comarca = parts[0].strip()
        ciudad = parts[1].strip() if len(parts) > 1 else parts[0].strip()
        return comarca, ciudad

    def _crear_evento(self, item, ubicacion):
        return Evento.objects.create(
            titulo=item.get("denominaci", "Sin título"),
            subtitulo=item.get("subt_tol") or "",
            descripcion=item.get("descripcio") or item.get("descripci", ""),
            fecha_inicio=parse_date(item.get("data_inici", "")[:10]),
            fecha_fin=parse_date(item.get("data_fi", "")[:10]),
            fecha_fin_aproximada=self._parse_bool(item.get("data_fi_aproximada")),
            horario=item.get("horari") or "",
            es_gratuito=self._parse_bool(item.get("gratuita")),
            es_permanente=self._parse_bool(item.get("permanent")),
            ocultar_fechas=self._parse_bool(
                item.get("ocultarpermanent") or item.get("amagar_dates")
            ),
            modalidad=item.get("modalitat") or "",
            es_destacada=self._parse_bool(item.get("destacada")),
            precio_entrada=self._parse_price(item.get("entrades")),
            url_entrades=item.get("linkbotoentrades"),
            nom_boto_entrades=item.get("nombotoentrades") or "",
            url_web=(
                item.get("enlla_os", "").split(",")[0].strip() if item.get("enlla_os") else None
            ),
            url_activitat=item.get("urlactivitat"),
            imagen_url=self._parse_image(item.get("imatges")),
            imagen_app_url=self._parse_image(item.get("imgapp")),
            video_url=(
                item.get("v_deos", "").split(",")[0].strip() if item.get("v_deos") else None
            ),
            ubicacion=ubicacion,
        )

    def _asignar_categorias(self, evento, item, categorias_db):
        tags_str = item.get("tags_categor_es", "")
        if tags_str:
            mapped_slugs = {
                self.CATEGORY_MAPPING[tag.strip()]
                for tag in tags_str.split(",")
                if tag.strip() in self.CATEGORY_MAPPING
            } or {"Altres"}
        else:
            mapped_slugs = {"Altres"}

        for cat_nombre in mapped_slugs:
            if cat_nombre in categorias_db:
                evento.categorias.add(categorias_db[cat_nombre])
