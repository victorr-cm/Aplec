from django_filters.rest_framework import DjangoFilterBackend

from rest_framework import filters, generics
from rest_framework.permissions import AllowAny

from .filters import EventoFilter
from .models import Categoria, Evento
from .serializers import (
    CategoriaSerializer,
    EventoDetailSerializer,
    EventoListSerializer,
    EventoMapaSerializer,
)


class CategoriaListView(generics.ListAPIView):
    """
    GET /api/categorias/
    Devuelve todas las categorías activas ordenadas alfabéticamente.
    No requiere autenticación, o si_???????????
    """

    pagination_class = None
    serializer_class = CategoriaSerializer
    permission_classes = [AllowAny]

    def get_queryset(self):
        return Categoria.objects.filter(activa=True).order_by("nombre")


class EventoListView(generics.ListAPIView):

    serializer_class = EventoListSerializer
    permission_classes = [AllowAny]
    filter_backends = [
        DjangoFilterBackend,  # PARA ACTIVA RLOS FILTROS PERSONALIZADOS DE filters.py
        filters.SearchFilter,  # para lo del ?search=
        filters.OrderingFilter,  # para lo del ?ordering=
    ]
    filterset_class = EventoFilter
    search_fields = ["titulo", "descripcion"]
    ordering_fields = ["fecha_inicio", "precio_entrada", "created_at"]
    ordering = ["fecha_inicio"]

    def get_queryset(self):
        return (
            Evento.objects.filter(activo=True)
            .select_related("ubicacion")
            .prefetch_related("categorias")  # optimizaciones en la query para evitar n+1
            .distinct()
        )


class EventoDetailView(generics.RetrieveAPIView):
    """
    GET /api/eventos/{id}/
    Devuelve el detalle completo de un evento activo, incluyendo dataset si existe.
    Retorna 404 si el evento no existe o está inactivo.
    """

    serializer_class = EventoDetailSerializer
    permission_classes = [AllowAny]
    lookup_url_kwarg = "id"

    def get_queryset(self):
        return (
            Evento.objects.filter(activo=True)
            .select_related("ubicacion", "dataset")
            .prefetch_related("categorias")  # optimizaciones en la query para evitar n+1
        )


class EventoMapaView(generics.ListAPIView):
    """
    GET /api/eventos/mapa/
    Devuelve eventos activos con datos mínimos para pintar marcadores en mapa.
    Acepta bounding box opcional con lat_min, lat_max, lon_min, lon_max.
    """

    pagination_class = None
    serializer_class = EventoMapaSerializer
    permission_classes = [AllowAny]

    def get_queryset(self):
        queryset = Evento.objects.filter(activo=True, ubicacion__isnull=False).select_related(
            "ubicacion"
        )

        lat_min = self.request.query_params.get("lat_min")
        lat_max = self.request.query_params.get("lat_max")
        lon_min = self.request.query_params.get("lon_min")
        lon_max = self.request.query_params.get("lon_max")

        if all(v is not None for v in [lat_min, lat_max, lon_min, lon_max]):
            try:
                lat_min = float(lat_min)
                lat_max = float(lat_max)
                lon_min = float(lon_min)
                lon_max = float(lon_max)
            except ValueError:
                return queryset

            queryset = queryset.filter(
                ubicacion__latitud__gte=lat_min,
                ubicacion__latitud__lte=lat_max,
                ubicacion__longitud__gte=lon_min,
                ubicacion__longitud__lte=lon_max,
            )

        return queryset.order_by("fecha_inicio", "id")
