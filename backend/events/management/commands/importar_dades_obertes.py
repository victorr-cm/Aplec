import os
import re

import requests

from django.core.management.base import BaseCommand
from django.db import transaction
from django.utils import timezone
from django.utils.dateparse import parse_date

from events.models import Categoria, Evento, EventoDataset, Ubicacion


class Command(BaseCommand):
    help = "Importa eventos del dataset de la Generalitat (Dades Obertes)"

    BASE_URL = "https://analisi.transparenciacatalunya.cat/resource/2n2k-gg9s.json"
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
        # Buscar el primer número con decimales o sin ellos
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
        # Tomar la primera imagen si hay varias separadas por coma
        first_img = text.split(",")[0].strip()
        if not first_img:
            return None
        if first_img.startswith("http"):
            return first_img
        return f"{self.IMAGE_BASE_URL}{first_img}"

    def handle(self, *args, **options):
        limit_total = options.get("limit")
        desde_fecha = options.get("desde")

        # 1. Cargar categorias en memoria (dict nombre -> obj)
        categorias_db = {c.nombre: c for c in Categoria.objects.all()}

        offset = 0
        limit_page = 1000
        creados = 0
        saltados = 0
        errores = 0

        self.stdout.write(
            self.style.SUCCESS("Iniciando importación desde la API de Dades Obertes...")
        )

        while True:
            params = {
                "$limit": limit_page,
                "$offset": offset,
                "$order": "data_inici DESC",
            }

            where_clauses = []
            if desde_fecha:
                where_clauses.append(f"data_inici >= '{desde_fecha}T00:00:00'")

            if options.get("solo_activos"):
                today_str = timezone.now().date().isoformat()
                # Un evento no está cerrado si su fecha de fin es >= hoy
                # O si no tiene fecha de fin (es puntual), si su fecha de inicio es >= hoy
                where_clauses.append(
                    f"(data_fi >= '{today_str}T00:00:00' OR "
                    f"(data_fi IS NULL AND data_inici >= '{today_str}T00:00:00'))"
                )

            if where_clauses:
                params["$where"] = " AND ".join(where_clauses)

            headers = {}
            token = os.environ.get("SOCRATA_APP_TOKEN")
            if token:
                headers["X-App-Token"] = token

            try:
                response = requests.get(self.BASE_URL, params=params, headers=headers, timeout=30)
                response.raise_for_status()
                data = response.json()
            except Exception as e:
                self.stdout.write(self.style.ERROR(f"Error en la petición API: {e}"))
                break

            if not data:
                break

            for item in data:
                # Comprobar límite total si se pasó
                if limit_total and creados >= limit_total:
                    break

                external_id = item.get("codi")
                if not external_id:
                    continue

                if EventoDataset.objects.filter(external_id=external_id).exists():
                    saltados += 1
                    continue

                try:
                    with transaction.atomic():
                        # c. Crear o reutilizar Ubicacion por venue
                        venue = item.get("nom_organitzador")
                        email = item.get("email_organitzador")
                        telefono = item.get("tel_fon_organitzador")

                        comarca_municipi = item.get("comarca_i_municipi", "")
                        comarca = None
                        ciudad = None
                        if comarca_municipi:
                            parts = comarca_municipi.split("/")
                            comarca = parts[0].strip()
                            if len(parts) > 1:
                                ciudad = parts[1].strip()
                            else:
                                ciudad = parts[0].strip()

                        latitud = item.get("latitud")
                        longitud = item.get("longitud")
                        direccion = item.get("adre_a")
                        codigo_postal = item.get("codi_postal")

                        ubicacion, _ = Ubicacion.objects.get_or_create(
                            venue=venue,
                            defaults={
                                "email": email,
                                "telefono": telefono,
                                "ciudad": ciudad,
                                "direccion": direccion,
                                "codigo_postal": codigo_postal,
                                "comarca": comarca,
                                "latitud": latitud if latitud else None,
                                "longitud": longitud if longitud else None,
                            },
                        )

                        # d. Crear Evento
                        evento = Evento.objects.create(
                            titulo=item.get("denominaci", "Sin título"),
                            subtitulo=item.get("subt_tol"),
                            descripcion=item.get("descripci"),
                            fecha_inicio=parse_date(item.get("data_inici", "")[:10]),
                            fecha_fin=parse_date(item.get("data_fi", "")[:10]),
                            fecha_fin_aproximada=self._parse_bool(item.get("data_fi_aproximada")),
                            horario=item.get("horari"),
                            es_gratuito=self._parse_bool(item.get("gratuita")),
                            es_permanente=self._parse_bool(item.get("permanent")),
                            ocultar_fechas=self._parse_bool(
                                item.get("ocultarpermanent") or item.get("amagar_dates")
                            ),
                            modalidad=item.get("modalitat"),
                            es_destacada=self._parse_bool(item.get("destacada")),
                            precio_entrada=self._parse_price(item.get("entrades")),
                            url_entrades=item.get("linkbotoentrades"),
                            nom_boto_entrades=item.get("nombotoentrades"),
                            url_web=(
                                item.get("enlla_os", "").split(",")[0].strip()
                                if item.get("enlla_os")
                                else None
                            ),
                            url_activitat=item.get("urlactivitat"),
                            imagen_url=self._parse_image(item.get("imatges")),
                            imagen_app_url=self._parse_image(item.get("imgapp")),
                            video_url=(
                                item.get("v_deos", "").split(",")[0].strip()
                                if item.get("v_deos")
                                else None
                            ),
                            ubicacion=ubicacion,
                        )

                        # e. Crear EventoDataset vinculado
                        EventoDataset.objects.create(
                            evento=evento,
                            external_id=external_id,
                            url_original=item.get("url_organitzador"),
                            raw_data=item,
                        )

                        # f. Asociar categorias segun mapeo
                        tags_str = item.get("tags_categor_es", "")
                        if tags_str:
                            tags_list = tags_str.split(",")
                            mapped_slugs = set()
                            for tag in tags_list:
                                tag = tag.strip()
                                cat_nombre = self.CATEGORY_MAPPING.get(tag)
                                if cat_nombre:
                                    mapped_slugs.add(cat_nombre)

                            if not mapped_slugs:
                                mapped_slugs.add("Altres")

                            for cat_nombre in mapped_slugs:
                                if cat_nombre in categorias_db:
                                    evento.categorias.add(categorias_db[cat_nombre])
                        else:
                            # Si no hay tags, asignar Altres
                            if "Altres" in categorias_db:
                                evento.categorias.add(categorias_db["Altres"])

                        creados += 1

                except Exception as e:
                    self.stdout.write(self.style.WARNING(f"Error procesando {external_id}: {e}"))
                    errores += 1

            # Control de fin de bucle central
            if limit_total and creados >= limit_total:
                break

            if len(data) < limit_page:
                break

            offset += limit_page
            self.stdout.write(f"Procesando página... offset {offset}")

        self.stdout.write(
            self.style.SUCCESS(
                f"\nImportación completada:\n"
                f"- Creados: {creados}\n"
                f"- Saltados (ya existían): {saltados}\n"
                f"- Errores: {errores}"
            )
        )
