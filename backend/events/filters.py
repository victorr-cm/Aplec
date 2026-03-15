import django_filters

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
        ]

    def filter_categoria(self, queryset, name, value):
        # NOSE COMO LO QUIEREN LOS DE FRONt, SI Asi con ?orderin=precio_Entrada
        # o con ?ordering=precio con alias, lo dejo con el nombre real del campo
        # para evitar confusiones
        ids = [int(v) for v in self.request.query_params.getlist("categoria") if v.isdigit()]
        if not ids:
            return queryset
        return queryset.filter(categorias__id__in=ids).distinct()
