from django_filters.rest_framework import DjangoFilterBackend

from django.utils import timezone

from rest_framework import filters, generics, status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response

from .filters import EventoFilter
from .models import Categoria, Evento, EventoUsuario, SolicitudAcceso
from .serializers import (
    CategoriaSerializer,
    EventoDetailSerializer,
    EventoListSerializer,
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
        # Asignamos automáticamente el creador y un estado inicial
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
        # Filtramos solicitudes donde el creador del evento relacionado sea el usuario actual
        return SolicitudAcceso.objects.filter(evento_usuario__creador=self.request.user)


class SolicitudAccesoUpdateView(generics.UpdateAPIView):
    """
    PATCH /api/eventos/solicitudes/{id}/responder/
    Permite al dueño del evento aceptar o rechazar una solicitud.
    """

    queryset = SolicitudAcceso.objects.all()
    serializer_class = SolicitudAccesoSerializer
    permission_classes = [IsAuthenticated]
    lookup_field = "id"

    def update(self, request, *args, **kwargs):
        solicitud = self.get_object()

        # Seguridad: Solo el dueño del evento puede responder
        if solicitud.evento_usuario.creador != request.user:
            return Response(
                {"error": "No tienes permiso para responder a esta solicitud."},
                status=status.HTTP_403_FORBIDDEN,
            )

        # Obtenemos el nuevo estado
        nuevo_estado = request.data.get("estado")
        if nuevo_estado not in ["aceptada", "rechazada"]:
            return Response(
                {"error": "El estado debe ser 'aceptada' o 'rechazada'."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Actualizamos la solicitud
        solicitud.estado = nuevo_estado
        solicitud.responded_at = timezone.now()
        solicitud.save()

        return Response(self.get_serializer(solicitud).data)
