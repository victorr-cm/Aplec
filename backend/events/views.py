from django_filters.rest_framework import DjangoFilterBackend

from rest_framework import filters, generics
from rest_framework.permissions import AllowAny

from .filters import EventoFilter
from .models import Categoria, Evento
from .serializers import CategoriaSerializer, EventoDetailSerializer, EventoListSerializer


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
