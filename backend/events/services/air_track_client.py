import hashlib
from datetime import datetime

import requests

from django.conf import settings
from django.db import transaction

from events.models import Categoria, Evento, EventoDataset, Ubicacion


def _external_id(titol: str, creador: str, inici: str) -> str:
    raw = f"{titol}|{creador}|{inici}"
    return hashlib.sha256(raw.encode()).hexdigest()[:40]


def _parse_date(iso_str):
    if not iso_str:
        return None
    try:
        dt = datetime.fromisoformat(iso_str.replace("Z", "+00:00"))
        return dt.date()
    except (ValueError, AttributeError):
        return None


def _get_or_create_categoria() -> Categoria:
    cat, _ = Categoria.objects.get_or_create(nombre="Natura i esport")
    return cat


def importar_eventos_air_track(stdout=None) -> dict:
    api_url = getattr(settings, "AIR_TRACK_API_URL", "")
    api_key = getattr(settings, "AIR_TRACK_API_KEY", "")

    if not api_url:
        if stdout:
            stdout.write("AirTrack: AIR_TRACK_API_URL not configured, skipping.")
        return {"creados": 0, "actualizados": 0, "errores": 0}

    try:
        response = requests.get(
            api_url,
            headers={"X-API-Key": api_key},
            timeout=10,
        )
        response.raise_for_status()
        data = response.json()
    except requests.RequestException as e:
        if stdout:
            stdout.write(f"AirTrack: connection error — {e}")
        return {"creados": 0, "actualizados": 0, "errores": 1}

    events = data.get("events") or []
    categoria = _get_or_create_categoria()
    creados = actualizados = errores = 0

    for event_data in events:
        titol = event_data.get("titol") or ""
        creador = event_data.get("creador") or ""
        dates = event_data.get("dates") or {}
        inici = dates.get("inici") or ""
        ext_id = _external_id(titol, creador, inici)

        try:
            existing = EventoDataset.objects.filter(external_id=ext_id).first()
            if existing:
                with transaction.atomic():
                    distancia = event_data.get("distancia")
                    ev = existing.evento
                    ev.titulo = titol or "Sense títol"
                    ev.descripcion = event_data.get("descripcio") or ""
                    ev.imagen_url = event_data.get("imatge")
                    ev.horario = f"Distància: {distancia / 1000:.1f} km" if distancia else ""
                    ev.save(update_fields=["titulo", "descripcion", "imagen_url", "horario"])
                actualizados += 1
            else:
                with transaction.atomic():
                    coords = event_data.get("coordenadesInici") or {}
                    ubicacion = Ubicacion.objects.create(
                        venue=event_data.get("ubicacio") or "",
                        latitud=coords.get("lat"),
                        longitud=coords.get("lng"),
                    )

                    fecha_inicio = _parse_date(inici)
                    fecha_trobada = _parse_date(dates.get("trobada"))
                    fecha_fin = (
                        fecha_trobada
                        if fecha_trobada and fecha_trobada != fecha_inicio
                        else fecha_inicio
                    )
                    distancia = event_data.get("distancia")

                    evento = Evento.objects.create(
                        titulo=titol or "Sense títol",
                        descripcion=event_data.get("descripcio") or "",
                        fecha_inicio=fecha_inicio,
                        fecha_fin=fecha_fin,
                        imagen_url=event_data.get("imatge"),
                        horario=f"Distància: {distancia / 1000:.1f} km" if distancia else "",
                        ubicacion=ubicacion,
                        tipo="air_track",
                        activo=True,
                        es_gratuito=True,
                    )
                    evento.categorias.add(categoria)
                    EventoDataset.objects.create(
                        evento=evento,
                        external_id=ext_id,
                        raw_data=event_data,
                    )
                creados += 1
        except Exception as e:
            if stdout:
                stdout.write(f"AirTrack: error processing '{titol}' — {e}")
            errores += 1

    return {"creados": creados, "actualizados": actualizados, "errores": errores}
