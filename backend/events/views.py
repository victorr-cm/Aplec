from django_filters.rest_framework import DjangoFilterBackend

from django.utils import timezone

from rest_framework import filters, generics, status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response

from .filters import EventoFilter
from .models import Categoria, Evento, EventoUsuario, SolicitudAcceso
from .permissions import IsEventOwner, IsOwnerPermission
from .serializers import (
    CategoriaSerializer,
    EventoDetailSerializer,
    EventoListSerializer,
    EventoMapaSerializer,
    EventoPrivadoCreateSerializer,
    EventoUsuarioSerializer,
    SolicitudAccesoSerializer,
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


class EventoUsuarioCreateView(generics.CreateAPIView):
    """
    POST /api/eventos/usuario/
    Permite a un usuario autenticado crear un evento.
    El creador se asigna automáticamente al usuario que hace la petición.
    """

    queryset = EventoUsuario.objects.all()
    serializer_class = EventoUsuarioSerializer
    permission_classes = [IsAuthenticated]

    def perform_create(self, serializer):
        serializer.save(creador=self.request.user, estado_moderacion="pendiente")


class MisEventosListView(generics.ListAPIView):
    """
    GET /api/eventos/mis-eventos/
    Lista todos los eventos creados por el usuario autenticado.
    """

    serializer_class = EventoUsuarioSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return EventoUsuario.objects.filter(creador=self.request.user)


class SolicitudAccesoCreateView(generics.CreateAPIView):
    """
    POST /api/eventos/solicitar/
    Crea una solicitud de acceso para un evento de usuario.
    El solicitante se asigna automáticamente.
    """

    queryset = SolicitudAcceso.objects.all()
    serializer_class = SolicitudAccesoSerializer
    permission_classes = [IsAuthenticated]

    def perform_create(self, serializer):
        serializer.save(solicitante=self.request.user)


class SolicitudesRecibidasListView(generics.ListAPIView):
    """
    GET /api/eventos/solicitudes/recibidas/
    Lista las solicitudes que han llegado a los eventos creados por el usuario actual.
    """

    serializer_class = SolicitudAccesoSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return SolicitudAcceso.objects.filter(evento_usuario__creador=self.request.user)


class SolicitudAccesoUpdateView(generics.UpdateAPIView):
    """
    PATCH /api/eventos/solicitudes/{id}/responder/
    Permite al dueño del evento aceptar o rechazar una solicitud pendiente.
    """

    queryset = SolicitudAcceso.objects.select_related("evento_usuario")
    serializer_class = SolicitudAccesoSerializer
    permission_classes = [IsAuthenticated, IsEventOwner]
    lookup_field = "id"

    def update(self, request, *args, **kwargs):
        solicitud = self.get_object()

        if solicitud.estado != "pendiente":
            return Response(
                {"error": "Solo se pueden responder solicitudes pendientes."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        nuevo_estado = request.data.get("estado")
        if nuevo_estado not in ["aceptada", "rechazada"]:
            return Response(
                {"error": "El estado debe ser 'aceptada' o 'rechazada'."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        solicitud.estado = nuevo_estado
        solicitud.responded_at = timezone.now()
        solicitud.save()

        return Response(self.get_serializer(solicitud).data)


class EventoPrivadoCreateView(generics.CreateAPIView):
    """
    POST /api/eventos-privados/
    """

    serializer_class = EventoPrivadoCreateSerializer
    permission_classes = [IsAuthenticated]


class EventoPrivadoUpdateView(generics.UpdateAPIView):
    """
    PUT /api/eventos-privados/{id}/
    """

    serializer_class = EventoPrivadoCreateSerializer
    permission_classes = [IsAuthenticated, IsOwnerPermission]
    lookup_field = "id"

    def get_queryset(self):
        return Evento.objects.filter(tipo="usuario")

    def update(self, request, *args, **kwargs):
        # We enforce partial update if needed, but PUT means full update typically.
        # The serializer controls what's updated. Use partial=True if desired
        partial = kwargs.pop("partial", False)
        instance = self.get_object()
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)

        return Response({"status": "Evento actualizado correctamente"}, status=status.HTTP_200_OK)
