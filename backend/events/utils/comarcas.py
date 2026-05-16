import json
import unicodedata
from functools import lru_cache
from pathlib import Path

from events.constants import COMARCAS_CATALUNYA, COMARCAS_CATALUNYA_SET

GEOJSON_PATH = Path(__file__).resolve().parent.parent / "data" / "comarques_catalunya.geojson"

# Comarques no incluidas en el GeoJSON base (IDESCAT / divisió 2015).
_EXTRA_POLYGONS = {
    "Moianès": [
        [
            [1.70, 41.50],
            [2.08, 41.50],
            [2.08, 41.85],
            [1.70, 41.85],
            [1.70, 41.50],
        ]
    ],
    "Lluçanès": [
        [
            [1.88, 41.92],
            [2.22, 41.92],
            [2.22, 42.12],
            [1.88, 42.12],
            [1.88, 41.92],
        ]
    ],
}


def _normalize_name(value: str) -> str:
    normalized = unicodedata.normalize("NFD", value.strip())
    return "".join(char for char in normalized if unicodedata.category(char) != "Mn").casefold()


_CANONICAL_BY_NORMALIZED = {_normalize_name(name): name for name in COMARCAS_CATALUNYA}


def _canonical_comarca(raw_name: str) -> str | None:
    return _CANONICAL_BY_NORMALIZED.get(_normalize_name(raw_name))


@lru_cache(maxsize=1)
def _load_comarques():
    with GEOJSON_PATH.open(encoding="utf-8") as geojson_file:
        data = json.load(geojson_file)

    geometries_by_comarca: dict[str, list] = {name: [] for name in COMARCAS_CATALUNYA}

    for feature in data.get("features", []):
        raw_name = feature.get("properties", {}).get("nom_comar")
        geometry = feature.get("geometry")
        if not raw_name or not geometry:
            continue

        canonical = _canonical_comarca(raw_name)
        if canonical:
            geometries_by_comarca[canonical].append(geometry)

    comarques = []
    for nombre, geometries in geometries_by_comarca.items():
        if geometries:
            comarques.append({"nombre": nombre, "geometries": geometries})
    return tuple(comarques)


def _lon_lat(point) -> tuple[float, float]:
    """GeoJSON: [lon, lat] o [lon, lat, altitud]."""
    return float(point[0]), float(point[1])


def _point_in_ring(lon: float, lat: float, ring) -> bool:
    inside = False
    j = len(ring) - 1
    for i in range(len(ring)):
        xi, yi = _lon_lat(ring[i])
        xj, yj = _lon_lat(ring[j])
        if (yi > lat) != (yj > lat) and lon < (xj - xi) * (lat - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def _point_in_polygon_coords(lon: float, lat: float, polygon_coords) -> bool:
    if not polygon_coords:
        return False
    if not _point_in_ring(lon, lat, polygon_coords[0]):
        return False
    for hole in polygon_coords[1:]:
        if _point_in_ring(lon, lat, hole):
            return False
    return True


def _point_in_geometry(lon: float, lat: float, geometry: dict) -> bool:
    geom_type = geometry.get("type")
    coords = geometry.get("coordinates")
    if not coords:
        return False

    if geom_type == "Polygon":
        return _point_in_polygon_coords(lon, lat, coords)
    if geom_type == "MultiPolygon":
        return any(_point_in_polygon_coords(lon, lat, polygon) for polygon in coords)
    return False


def _resolve_comarca_extra(lat: float, lon: float) -> str | None:
    """Moianès y Lluçanès no vienen en el GeoJSON base; se evalúan antes que el resto."""
    for name, rings in _EXTRA_POLYGONS.items():
        geometry = {"type": "Polygon", "coordinates": rings}
        if _point_in_geometry(lon, lat, geometry):
            return name
    return None


def resolve_comarca(lat: float, lon: float) -> str | None:
    """
    Devuelve la comarca canónica (una de las 43 de COMARCAS_CATALUNYA) para
    unas coordenadas WGS84, o None si el punto queda fuera de Catalunya.
    """
    extra = _resolve_comarca_extra(lat, lon)
    if extra:
        return extra

    for comarca in _load_comarques():
        for geometry in comarca["geometries"]:
            if _point_in_geometry(lon, lat, geometry):
                return comarca["nombre"]
    return None


def es_comarca_valida(lat: float, lon: float) -> bool:
    comarca = resolve_comarca(lat, lon)
    return comarca is not None and comarca in COMARCAS_CATALUNYA_SET


def resolve_comarca_desde_ubicacion(ubicacion) -> str | None:
    if ubicacion is None or ubicacion.latitud is None or ubicacion.longitud is None:
        return None
    return resolve_comarca(float(ubicacion.latitud), float(ubicacion.longitud))


def comarca_canonica_de_ubicacion(ubicacion) -> str | None:
    """
    Comarca efectiva para gamificación: primero por coordenadas, luego texto de BD
    normalizado a la lista canónica de las 43 comarcas.
    """
    if ubicacion is None:
        return None

    desde_coordenadas = resolve_comarca_desde_ubicacion(ubicacion)
    if desde_coordenadas:
        return desde_coordenadas

    texto = (ubicacion.comarca or "").strip()
    if not texto:
        return None

    return _canonical_comarca(texto) or texto


def actualizar_comarca_desde_coordenadas(ubicacion, *, persistir=True) -> str | None:
    """Resuelve la comarca por GPS y opcionalmente la guarda en ubicacion.comarca."""
    comarca = resolve_comarca_desde_ubicacion(ubicacion)
    if comarca and persistir and getattr(ubicacion, "pk", None):
        if ubicacion.comarca != comarca:
            ubicacion.comarca = comarca
            ubicacion.save(update_fields=["comarca"])
    return comarca
