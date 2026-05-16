import django_filters

from django.db.models import F, FloatField, Value
from django.db.models.functions import ACos, Cast, Cos, Radians, Sin

from .models import Evento
from .utils.comarcas import resolve_comarca_desde_ubicacion


class EventoFilter(django_filters.FilterSet):
    """
    - categoria:    ID de categoría (acepta múltiples: ?categoria=1&categoria=3)
    - ciudad:       coincidencia parcial en ubicacion__ciudad (icontains)
    - comarca:      coincidencia parcial en ubicacion__comarca (icontains)
    - fecha_desde:  eventos con fecha_inicio >= valor
    - fecha_hasta:  eventos con fecha_inicio <= valor
    - precio_max:   eventos con precio_entrada <= valor
    - es_gratuito:  filtro booleano exacto
    """

    categoria = django_filters.CharFilter(method="filter_categoria")
    ciudad = django_filters.CharFilter(field_name="ubicacion__ciudad", lookup_expr="icontains")
    comarca = django_filters.CharFilter(field_name="ubicacion__comarca", lookup_expr="icontains")
    fecha_desde = django_filters.DateFilter(field_name="fecha_inicio", lookup_expr="gte")
    fecha_hasta = django_filters.DateFilter(field_name="fecha_inicio", lookup_expr="lte")
    precio_max = django_filters.NumberFilter(field_name="precio_entrada", lookup_expr="lte")
    es_gratuito = django_filters.BooleanFilter(field_name="es_gratuito")
    lat = django_filters.NumberFilter(method="noop_param")
    lon = django_filters.NumberFilter(method="noop_param")
    radio_km = django_filters.NumberFilter(method="filter_radio_km")
    comarca_detectada = django_filters.CharFilter(method="filter_comarca_detectada")
    es_comarca_valida = django_filters.BooleanFilter(method="filter_es_comarca_valida")

    class Meta:
        model = Evento
        fields = [
            "categoria",
            "ciudad",
            "comarca",
            "fecha_desde",
            "fecha_hasta",
            "precio_max",
            "es_gratuito",
            "lat",
            "lon",
            "radio_km",
            "comarca_detectada",
            "es_comarca_valida",
        ]

    def noop_param(self, queryset, name, value):
        # lat/lon se leen junto con radio_km en filter_radio_km.
        return queryset

    def filter_categoria(self, queryset, name, value):
        # NOSE COMO LO QUIEREN LOS DE FRONt, SI Asi con ?orderin=precio_Entrada
        # o con ?ordering=precio con alias, lo dejo con el nombre real del campo
        # para evitar confusiones
        ids = [int(v) for v in self.request.query_params.getlist("categoria") if v.isdigit()]
        if not ids:
            return queryset
        return queryset.filter(categorias__id__in=ids).distinct()

    def filter_radio_km(self, queryset, name, value):
        lat = self.request.query_params.get("lat")
        lon = self.request.query_params.get("lon")
        try:
            lat = float(lat)
            lon = float(lon)
            radio_km = float(value)
        except (TypeError, ValueError):
            return queryset

        if radio_km < 0:
            return queryset.none()

        lat_field = Cast(F("ubicacion__latitud"), FloatField())
        lon_field = Cast(F("ubicacion__longitud"), FloatField())

        # Distancia Haversine simplificada sobre esfera terrestre (km).
        distance_expr = 6371.0 * ACos(
            Cos(Radians(Value(lat)))
            * Cos(Radians(lat_field))
            * Cos(Radians(lon_field) - Radians(Value(lon)))
            + Sin(Radians(Value(lat))) * Sin(Radians(lat_field))
        )

        return (
            queryset.filter(ubicacion__isnull=False)
            .annotate(distance_km=distance_expr)
            .filter(distance_km__lte=radio_km)
        )

    def _eventos_con_ubicacion(self, queryset):
        """Evita conflicto entre .only() del filtro y select_related del listado."""
        evento_ids = queryset.values_list("id", flat=True)
        return Evento.objects.filter(id__in=evento_ids).select_related("ubicacion")

    def filter_comarca_detectada(self, queryset, name, value):
        if not value:
            return queryset

        objetivo = value.strip().casefold()
        evento_ids = []
        for evento in self._eventos_con_ubicacion(queryset):
            comarca = resolve_comarca_desde_ubicacion(evento.ubicacion)
            if comarca and comarca.casefold() == objetivo:
                evento_ids.append(evento.id)
        return queryset.filter(id__in=evento_ids)

    def filter_es_comarca_valida(self, queryset, name, value):
        if value is None:
            return queryset

        from .utils.comarcas import es_comarca_valida

        evento_ids = []
        for evento in self._eventos_con_ubicacion(queryset):
            ubicacion = evento.ubicacion
            if ubicacion is None or ubicacion.latitud is None or ubicacion.longitud is None:
                valida = False
            else:
                valida = es_comarca_valida(float(ubicacion.latitud), float(ubicacion.longitud))
            if valida == value:
                evento_ids.append(evento.id)
        return queryset.filter(id__in=evento_ids)
