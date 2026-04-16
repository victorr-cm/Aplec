import django_filters

from django.db.models import F, FloatField, Value
from django.db.models.functions import ACos, Cast, Cos, Radians, Sin

from .models import Evento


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
