import base64
import hashlib
import json
import logging
import uuid
from datetime import date, datetime, timedelta
from datetime import timezone as dt_timezone

from django_filters.rest_framework import DjangoFilterBackend
from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from googleapiclient.discovery import build
from googleapiclient.errors import HttpError
from requests_oauthlib import OAuth2Session

from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.db import transaction
from django.db.models import Prefetch, Q
from django.http import JsonResponse
from django.shortcuts import get_object_or_404, redirect
from django.utils import timezone
from django.views.decorators.csrf import csrf_exempt

from rest_framework import filters, generics, status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.exceptions import PermissionDenied
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from feed.models import SwipeEvent
from notifications.services import send_push_notification

from .filters import EventoFilter
from .models import (
    Asistencia,
    Categoria,
    Evento,
    EventoGuardado,
    EventoUsuario,
    GoogleCalendarToken,
    SolicitudAcceso,
)
from .permissions import IsEventOwner, IsOwnerPermission
from .serializers import (
    AsistenciaProximoSerializer,
    AsistenciaSerializer,
    CategoriaSerializer,
    EventoDetailSerializer,
    EventoGuardadoSerializer,
    EventoListSerializer,
    EventoMapaSerializer,
    EventoPrivadoCreateSerializer,
    EventoUsuarioSerializer,
    HistorialAsistenciaSerializer,
    MisEventosSerializer,
    ResponderSolicitudPrivadaSerializer,
    SolicitudAccesoSerializer,
    SolicitudParticipanteSerializer,
)
from .utils.comarcas import es_comarca_valida, resolve_comarca
from .utils.geo import haversine_distance

logger = logging.getLogger(__name__)

GOOGLE_SCOPES = ["https://www.googleapis.com/auth/calendar.events"]
EVENTO_NO_ENCONTRADO_ERROR = {"error": "Evento no encontrado"}
FUERA_DE_VENTANA_HORARIA_ERROR = {"error": "Fuera de la ventana horaria del evento."}


def _calendar_oauth_configured():
    return bool(
        settings.GOOGLE_CALENDAR_CLIENT_ID
        and settings.GOOGLE_CALENDAR_CLIENT_SECRET
        and settings.GOOGLE_CALENDAR_REDIRECT_URI
    )


class ComarcaCoordenadasView(APIView):
    """
    GET /api/geo/comarca/?lat=&lon=
    Resuelve la comarca catalana (una de las 43 oficiales) para unas coordenadas WGS84.
    """

    permission_classes = [AllowAny]

    def get(self, request):
        lat_str = request.query_params.get("lat")
        lon_str = request.query_params.get("lon")

        if lat_str is None or lon_str is None:
            return Response(
                {"error": "Los parámetros 'lat' y 'lon' son obligatorios."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            lat = float(lat_str)
            lon = float(lon_str)
        except ValueError:
            return Response(
                {"error": "Los parámetros 'lat' y 'lon' deben ser números."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        if not (-90 <= lat <= 90 and -180 <= lon <= 180):
            return Response(
                {"error": "Coordenadas fuera de rango."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        comarca = resolve_comarca(lat, lon)
        return Response(
            {
                "lat": lat,
                "lon": lon,
                "comarca": comarca,
                "es_comarca_valida": es_comarca_valida(lat, lon),
            }
        )


class EventoComarcaView(APIView):
    """
    GET /api/eventos/<id>/comarca/
    Devuelve la comarca inferida a partir de las coordenadas del evento.
    """

    permission_classes = [AllowAny]

    def get(self, request, id):
        evento = get_object_or_404(
            Evento.objects.select_related("ubicacion"),
            id=id,
            activo=True,
        )
        ubicacion = evento.ubicacion
        if not ubicacion or ubicacion.latitud is None or ubicacion.longitud is None:
            return Response(
                {"error": "El evento no tiene coordenadas."},
                status=status.HTTP_404_NOT_FOUND,
            )

        return Response(
            {
                "evento_id": evento.id,
                "comarca": ubicacion.comarca_desde_coordenadas(),
                "es_comarca_valida": ubicacion.es_comarca_valida(),
            }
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

    def list(self, request, *args, **kwargs):
        cache_key = "categorias_list"
        cached = cache.get(cache_key)
        if cached is not None:
            return Response(cached)

        response = super().list(request, *args, **kwargs)
        cache.set(cache_key, response.data, timeout=3600)  # 1 hora
        return response


class EventoListView(generics.ListAPIView):

    LIST_CACHE_TTL = 300  # 5 minutos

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

    def _get_cache_key(self, request):
        params = sorted(request.query_params.items())
        params_str = "&".join(f"{k}={v}" for k, v in params)
        digest = hashlib.md5(params_str.encode()).hexdigest()  # noqa: S324
        return f"eventos_list_{digest}"

    def get_queryset(self):
        return (
            Evento.objects.filter(activo=True)
            .select_related("ubicacion", "evento_usuario")
            .prefetch_related("categorias")  # optimizaciones en la query para evitar n+1
            .distinct()
        )

    def list(self, request, *args, **kwargs):
        cache_key = self._get_cache_key(request)
        cached = cache.get(cache_key)
        if cached is not None:
            return Response(cached)

        response = super().list(request, *args, **kwargs)
        cache.set(cache_key, response.data, timeout=self.LIST_CACHE_TTL)
        return response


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
            .select_related("ubicacion", "dataset", "evento_usuario")
            .prefetch_related("categorias")  # optimizaciones en la query para evitar n+1
        )


class EventoMapaView(generics.ListAPIView):
    """
    GET /api/eventos/mapa/
    Devuelve eventos activos con datos mínimos para pintar marcadores en mapa.
    Acepta bounding box opcional con lat_min, lat_max, lon_min, lon_max.
    Hard-cap de 300 eventos para evitar respuestas gigantes.
    """

    MAP_CACHE_TTL = 300  # 5 minutos
    MAP_HARD_CAP = 300

    pagination_class = None
    serializer_class = EventoMapaSerializer
    permission_classes = [AllowAny]

    filter_backends = [
        DjangoFilterBackend,
        filters.SearchFilter,
        filters.OrderingFilter,
    ]
    filterset_class = EventoFilter
    search_fields = ["titulo", "descripcion"]
    ordering_fields = ["fecha_inicio", "precio_entrada", "created_at"]
    ordering = ["fecha_inicio"]

    def _get_cache_key(self, request):
        params = sorted(request.query_params.items())
        params_str = "&".join(f"{k}={v}" for k, v in params)
        digest = hashlib.md5(params_str.encode()).hexdigest()  # noqa: S324
        return f"eventos_mapa_{digest}"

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

        return queryset

    def filter_queryset(self, queryset):
        """Aplica filtros de DRF y luego el hard-cap de 300 eventos."""
        queryset = super().filter_queryset(queryset)
        return queryset[: self.MAP_HARD_CAP]

    def list(self, request, *args, **kwargs):
        cache_key = self._get_cache_key(request)
        cached = cache.get(cache_key)
        if cached is not None:
            return Response(cached)

        response = super().list(request, *args, **kwargs)
        cache.set(cache_key, response.data, timeout=self.MAP_CACHE_TTL)
        return response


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

    serializer_class = MisEventosSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return (
            EventoUsuario.objects.filter(creador=self.request.user)
            .select_related("evento", "evento__ubicacion")
            .prefetch_related("evento__categorias")
            .order_by("-evento__fecha_fin")
        )


class SolicitudAccesoCreateView(generics.CreateAPIView):
    serializer_class = SolicitudAccesoSerializer
    permission_classes = [IsAuthenticated]

    def create(self, request, *args, **kwargs):
        # Acepta tanto el ID de EventoUsuario como el ID de Evento para facilitar integración.
        evento_id = self.kwargs.get("id")
        evento_usuario = EventoUsuario.objects.filter(id=evento_id).first()
        if evento_usuario is None:
            evento_usuario = get_object_or_404(EventoUsuario, evento_id=evento_id)

        # Le pasamos el evento_usuario al serializador por el "context"
        serializer = self.get_serializer(
            data=request.data, context={"request": request, "evento_usuario": evento_usuario}
        )
        serializer.is_valid(raise_exception=True)

        # Guardamos forzando los datos
        self.perform_create(serializer, evento_usuario)
        headers = self.get_success_headers(serializer.data)
        return Response(serializer.data, status=status.HTTP_201_CREATED, headers=headers)

    def perform_create(self, serializer, evento_usuario):
        solicitante = self.request.user
        serializer.save(solicitante=solicitante, evento_usuario=evento_usuario)

        try:
            evento = evento_usuario.evento
            nombre = solicitante.username or solicitante.email
            send_push_notification(
                user=evento_usuario.creador,
                title="L'Aplec",
                body=f"{nombre} vol unir-se a '{evento.titulo}'.",
                n_type="solicitud",
                data={"type": "nova_solicitud", "evento_id": str(evento.id)},
                event=evento,
            )
        except Exception as e:
            print(f"Error enviando notificación al creador: {e}")


class SolicitudesRecibidasListView(generics.ListAPIView):
    """
    Lista las solicitudes pendientes de un evento en particular,
    solo si eres el dueño de ese evento.
    """

    serializer_class = SolicitudParticipanteSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        evento_id = self.kwargs.get("id")
        evento_usuario = get_object_or_404(EventoUsuario, id=evento_id)

        if evento_usuario.creador != self.request.user:
            raise PermissionDenied("No tienes permiso para ver solicitudes de este evento.")

        return SolicitudAcceso.objects.filter(
            evento_usuario=evento_usuario, estado="pendiente"
        ).select_related("solicitante")


class SolicitudParticipantesView(generics.ListAPIView):
    """
    GET /api/eventos-privados/{pk}/solicitudes/participantes/
    Lista todas las solicitudes (de cualquier estado) del evento, solo para el creador.
    """

    serializer_class = SolicitudParticipanteSerializer
    permission_classes = [IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        evento_usuario = get_object_or_404(EventoUsuario, pk=self.kwargs["pk"])
        if evento_usuario.creador != self.request.user:
            raise PermissionDenied("No tienes permiso para ver los participantes de este evento.")
        return (
            SolicitudAcceso.objects.filter(evento_usuario=evento_usuario)
            .select_related("solicitante")
            .order_by("estado", "-created_at")
        )


class ValidarQrPrivadoView(APIView):
    """
    POST /api/eventos-privados/{pk}/validar-qr/
    Valida un token QR de solicitud de acceso. Solo accesible por el creador del evento.
    """

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        token = request.data.get("token")
        if not token:
            return Response(
                {"error": "Se requiere el campo token."}, status=status.HTTP_400_BAD_REQUEST
            )

        evento_usuario = get_object_or_404(EventoUsuario, pk=pk)
        if evento_usuario.creador != request.user:
            return Response({"error": "Sin permiso."}, status=status.HTTP_403_FORBIDDEN)

        try:
            solicitud = SolicitudAcceso.objects.select_related("solicitante").get(
                evento_usuario=evento_usuario, token_qr=token
            )
        except (SolicitudAcceso.DoesNotExist, ValueError):
            return Response({"valid": False, "reason": "invalid"}, status=status.HTTP_200_OK)

        if solicitud.token_qr_usado:
            return Response({"valid": False, "reason": "already_used"}, status=status.HTTP_200_OK)

        solicitud.token_qr_usado = True
        solicitud.save(update_fields=["token_qr_usado"])

        # Update Asistencia record if it exists (REQ-A1-1, REQ-A1-3)
        try:
            Asistencia.objects.filter(
                user=solicitud.solicitante,
                evento=solicitud.evento_usuario.evento,
            ).update(status="completada", validated_at=timezone.now(), validation_method="qr")
        except Exception as e:
            print(f"Warning: could not update Asistencia after QR scan: {e}")

        nombre = solicitud.solicitante.username or solicitud.solicitante.email
        return Response({"valid": True, "nombre": nombre}, status=status.HTTP_200_OK)


class SolicitudAccesoUpdateView(generics.UpdateAPIView):
    """
    Permite al dueño del evento aceptar o rechazar una solicitud pendiente.
    """

    queryset = SolicitudAcceso.objects.select_related("evento_usuario")
    serializer_class = ResponderSolicitudPrivadaSerializer
    permission_classes = [IsAuthenticated, IsEventOwner]
    lookup_field = "id"
    lookup_url_kwarg = "solicitud_id"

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

        # Si se acepta, creamos automáticamente el registro de Asistencia (registrada)
        if nuevo_estado == "aceptada":
            Asistencia.objects.get_or_create(
                user=solicitud.solicitante, evento=solicitud.evento_usuario.evento
            )
            # Generar token QR si aún no existe
            if not solicitud.token_qr:
                solicitud.token_qr = uuid.uuid4()
                solicitud.save(update_fields=["token_qr"])

        # Notificar al solicitante
        try:
            evento = solicitud.evento_usuario.evento
            tipo_notificacion = (
                "solicitud_aceptada" if nuevo_estado == "aceptada" else "solicitud_rechazada"
            )
            if nuevo_estado == "aceptada":
                body = (
                    f"Has sido aceptado/a en {evento.titulo}. "
                    "Ya puedes ver tu entrada en Próximos."
                )
            else:
                body = f"Tu solicitud para {evento.titulo} no fue aceptada."
            send_push_notification(
                user=solicitud.solicitante,
                title="L'Aplec",
                body=body,
                n_type="decision",
                data={
                    "type": tipo_notificacion,
                    "evento_titulo": evento.titulo,
                    "evento_id": str(evento.id),
                },
                event=evento,
            )
        except Exception as e:
            # No bloqueamos la respuesta si falla el envío de la notificación
            print(f"Error enviando notificación: {e}")

        return Response(
            SolicitudAccesoSerializer(
                solicitud, context={"request": request, "evento_usuario": solicitud.evento_usuario}
            ).data
        )


class EventoPrivadoCreateView(generics.CreateAPIView):
    serializer_class = EventoPrivadoCreateSerializer
    permission_classes = [IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        evento = serializer.save()
        data = MisEventosSerializer(evento.evento_usuario).data
        data["id"] = evento.id
        return Response(data, status=status.HTTP_201_CREATED)


class EventoPrivadoUpdateView(generics.UpdateAPIView):
    """
    PUT /api/eventos-privados/{id}/
    """

    serializer_class = EventoPrivadoCreateSerializer
    permission_classes = [IsAuthenticated, IsOwnerPermission]
    lookup_field = "id"
    parser_classes = [MultiPartParser, FormParser, JSONParser]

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


class EventoPrivadoDeleteView(generics.DestroyAPIView):
    """
    DELETE /api/eventos-privados/{id}/eliminar/
    """

    permission_classes = [IsAuthenticated, IsOwnerPermission]
    lookup_field = "id"

    def get_queryset(self):
        return Evento.objects.filter(tipo="usuario")

    def perform_destroy(self, instance):
        ubicacion = instance.ubicacion
        instance.delete()
        if ubicacion is not None:
            ubicacion.delete()


class EventoGuardadoListView(generics.ListAPIView):
    """
    GET /api/eventos/guardados/
    Devuelve todos los eventos guardados (favoritos) del usuario autenticado.
    """

    serializer_class = EventoGuardadoSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return (
            EventoGuardado.objects.filter(usuario=self.request.user)
            .select_related("evento", "evento__ubicacion")
            .prefetch_related("evento__categorias")
            .order_by("-created_at")
        )


class EventoGuardadoCreateView(generics.CreateAPIView):
    """
    POST /api/eventos/guardados/
    Guarda un evento en favoritos del usuario autenticado.
    Body: { "evento_id": 42 }
    """

    serializer_class = EventoGuardadoSerializer
    permission_classes = [IsAuthenticated]

    def perform_create(self, serializer):
        serializer.save(usuario=self.request.user)

    def create(self, request, *args, **kwargs):
        # Si ya existe, devuelve 200 en vez de error
        evento = request.data.get("evento_id")
        existente = EventoGuardado.objects.filter(usuario=request.user, evento_id=evento).first()
        if existente:
            return Response(EventoGuardadoSerializer(existente).data, status=status.HTTP_200_OK)
        return super().create(request, *args, **kwargs)


class EventoGuardadoDeleteView(generics.DestroyAPIView):
    """
    DELETE /api/eventos/guardados/{evento_id}/
    Elimina un evento de favoritos del usuario autenticado.
    """

    permission_classes = [IsAuthenticated]
    lookup_url_kwarg = "evento_id"

    def get_object(self):
        return get_object_or_404(
            EventoGuardado, usuario=self.request.user, evento_id=self.kwargs["evento_id"]
        )


class HistorialEventosView(generics.ListAPIView):
    """
    GET /api/eventos/historial/
    Devuelve los eventos a los que el usuario ha asistido (Asistencia.status='completada').
    Acepta ?comarca=<nombre> para filtrar por comarca.
    """

    serializer_class = HistorialAsistenciaSerializer
    permission_classes = [IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        qs = (
            Asistencia.objects.filter(
                user=self.request.user,
                status="completada",
            )
            .select_related("evento", "evento__ubicacion", "evento__evento_usuario")
            .prefetch_related("evento__categorias")
            .order_by("-validated_at")
        )
        comarca = self.request.query_params.get("comarca")
        if comarca:
            qs = qs.filter(evento__ubicacion__comarca__icontains=comarca)
        return qs


class ProximosEventosView(generics.ListAPIView):
    """
    GET /api/eventos/proximos/
    Devuelve los eventos futuros en los que el usuario está registrado (status='registrada').
    """

    serializer_class = AsistenciaProximoSerializer
    permission_classes = [IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        return (
            Asistencia.objects.filter(
                user=self.request.user,
                status="registrada",
            )
            .filter(
                Q(evento__fecha_inicio__gte=timezone.now().date())
                | Q(evento__fecha_inicio__isnull=True)
            )
            .select_related("evento", "evento__ubicacion", "evento__evento_usuario")
            .prefetch_related(
                "evento__categorias",
                Prefetch(
                    "evento__evento_usuario__solicitudes",
                    queryset=SolicitudAcceso.objects.filter(
                        estado="aceptada", solicitante=self.request.user
                    ),
                    to_attr="solicitudes_aceptadas_usuario",
                ),
            )
            .order_by("evento__fecha_inicio")
        )


class EventoAceptarView(generics.GenericAPIView):
    """
    POST /api/eventos/{id}/aceptar/
    Registra el swipe como 'like' y guarda el evento en favoritos (SavedEvent).
    """

    permission_classes = [IsAuthenticated]

    def post(self, request, *args, **kwargs):
        evento = get_object_or_404(Evento, id=self.kwargs.get("id"), activo=True)
        user = request.user

        # 1. Registrar en SwipeEvent (direction 'like')
        SwipeEvent.objects.update_or_create(
            user=user, event=evento, defaults={"direction": "like"}
        )

        # 2. Registrar en EventoGuardado (SavedEvent)
        guardado, created = EventoGuardado.objects.get_or_create(usuario=user, evento=evento)

        serializer = EventoGuardadoSerializer(guardado)
        return Response(
            serializer.data, status=status.HTTP_201_CREATED if created else status.HTTP_200_OK
        )


class EventoRechazarView(generics.GenericAPIView):
    """
    POST /api/eventos/{id}/rechazar/
    Registra el swipe como 'dislike'.
    """

    permission_classes = [IsAuthenticated]

    def post(self, request, *args, **kwargs):
        evento = get_object_or_404(Evento, id=self.kwargs.get("id"), activo=True)
        user = request.user

        # 1. Registrar en SwipeEvent (direction 'dislike')
        SwipeEvent.objects.update_or_create(
            user=user, event=evento, defaults={"direction": "dislike"}
        )

        return Response({"status": "Evento rechazado"}, status=status.HTTP_201_CREATED)


def _save_credentials(user, creds):

    expiry = creds.expiry
    if expiry and expiry.tzinfo is not None:
        expiry = expiry.replace(tzinfo=None)  # quitar timezone

    GoogleCalendarToken.objects.update_or_create(
        user=user,
        defaults={
            "access_token": creds.token,
            "refresh_token": creds.refresh_token or "",
            "token_uri": creds.token_uri,
            "client_id": creds.client_id,
            "client_secret": creds.client_secret,
            "scopes": json.dumps(list(creds.scopes or [])),
            "expiry": expiry,
        },
    )


def _get_valid_credentials(user):
    try:
        token_obj = GoogleCalendarToken.objects.get(user=user)
    except GoogleCalendarToken.DoesNotExist:
        return None

    creds = Credentials(
        token=token_obj.access_token,
        refresh_token=token_obj.refresh_token,
        token_uri=token_obj.token_uri,
        client_id=token_obj.client_id,
        client_secret=token_obj.client_secret,
        scopes=json.loads(token_obj.scopes),
    )
    # No tocamos expiry, dejamos que google-auth haga refresh si falla
    return creds


@csrf_exempt  # NOSONAR — endpoint GET protegido por JWT, no modifica estado
@api_view(["GET"])
@permission_classes([AllowAny])
def google_oauth_start(request):
    from rest_framework_simplejwt.tokens import AccessToken

    if not _calendar_oauth_configured():
        return JsonResponse(
            {"error": "Google Calendar no está configurado en el servidor."}, status=503
        )

    token = request.query_params.get("token")
    try:
        decoded = AccessToken(token)
        user_id = decoded["user_id"]
    except Exception:
        return JsonResponse({"error": "Token inválido."}, status=401)

    state_data = base64.urlsafe_b64encode(json.dumps({"user_id": user_id}).encode()).decode()

    oauth = OAuth2Session(
        client_id=settings.GOOGLE_CALENDAR_CLIENT_ID,
        redirect_uri=settings.GOOGLE_CALENDAR_REDIRECT_URI,
        scope=GOOGLE_SCOPES,
    )
    auth_url, state = oauth.authorization_url(
        "https://accounts.google.com/o/oauth2/auth",
        access_type="offline",
        prompt="consent",
        state=state_data,
    )
    request.session["oauth_state"] = state

    return redirect(auth_url)


@csrf_exempt  # NOSONAR
@api_view(["GET"])
@permission_classes([AllowAny])
def google_oauth_callback(request):
    if not _calendar_oauth_configured():
        return JsonResponse(
            {"error": "Google Calendar no está configurado en el servidor."}, status=503
        )

    state_encoded = request.query_params.get("state")

    try:
        state_data = json.loads(base64.urlsafe_b64decode(state_encoded).decode())
        user_id = state_data["user_id"]
    except Exception:
        return JsonResponse({"error": "Invalid state."}, status=400)

    user_model = get_user_model()
    user = get_object_or_404(user_model, id=user_id)

    oauth = OAuth2Session(
        client_id=settings.GOOGLE_CALENDAR_CLIENT_ID,
        redirect_uri=settings.GOOGLE_CALENDAR_REDIRECT_URI,
        state=state_encoded,
    )
    token = oauth.fetch_token(
        "https://oauth2.googleapis.com/token",
        authorization_response=request.build_absolute_uri(),
        client_secret=settings.GOOGLE_CALENDAR_CLIENT_SECRET,
    )

    # Extraer expiry del token de requests_oauthlib
    expiry = None
    if token.get("expires_at"):
        expiry = datetime.fromtimestamp(token["expires_at"], tz=dt_timezone.utc)

    creds = Credentials(
        token=token["access_token"],
        refresh_token=token.get("refresh_token", ""),
        token_uri="https://oauth2.googleapis.com/token",
        client_id=settings.GOOGLE_CALENDAR_CLIENT_ID,
        client_secret=settings.GOOGLE_CALENDAR_CLIENT_SECRET,
        scopes=GOOGLE_SCOPES,
    )
    creds.expiry = expiry  # <- asignamos el expiry correctamente

    _save_credentials(user, creds)
    return redirect(settings.GOOGLE_CALENDAR_OAUTH_SUCCESS_REDIRECT)


def _is_fecha_valida(fecha):
    if fecha is None:
        return False
    if fecha.year > 2100:  # cubre 9999, 2222, etc
        return False
    if fecha < date.today():
        return False
    return True


def _build_event_location(evento):
    if not evento.ubicacion:
        return ""

    parts = filter(
        None, [evento.ubicacion.venue, evento.ubicacion.direccion, evento.ubicacion.ciudad]
    )
    return ", ".join(parts)


def _build_google_event_body(evento):
    return {
        "summary": evento.titulo,
        "description": evento.descripcion or "",
        "location": _build_event_location(evento),
        "start": {"date": str(evento.fecha_inicio)},
        "end": {"date": str(evento.fecha_fin or evento.fecha_inicio)},
        "reminders": {"useDefault": True},
    }


def _insert_google_calendar_event(creds, event_body):
    service = build("calendar", "v3", credentials=creds)
    return service.events().insert(calendarId="primary", body=event_body).execute()


def _handle_calendar_http_error(request, exc, event_body, creds):
    print(f"HttpError status: {exc.resp.status}")
    print(f"HttpError content: {exc.content}")

    if exc.resp.status == 401:
        try:
            creds.refresh(Request())
            _save_credentials(request.user, creds)
            return _insert_google_calendar_event(creds, event_body), None
        except Exception as e:
            print(f"Refresh error: {e}")
            GoogleCalendarToken.objects.filter(user=request.user).delete()
            return None, JsonResponse(
                {"error": "Token revocado.", "auth_url": "/api/google/auth/"}, status=401
            )

    if exc.resp.status == 403:
        return None, JsonResponse(
            {"error": "Sin permisos para acceder al calendario."}, status=403
        )

    return None, JsonResponse({"error": f"Error de la API de Google: {exc}"}, status=502)


def _parse_user_coordinates(request):
    user_lat = request.data.get("latitude")
    user_lon = request.data.get("longitude")

    if user_lat is None or user_lon is None:
        return (
            None,
            None,
            Response(
                {"error": "Se requieren las coordenadas 'latitude' y 'longitude' en el body"},
                status=status.HTTP_400_BAD_REQUEST,
            ),
        )

    try:
        return float(user_lat), float(user_lon), None
    except ValueError:
        return (
            None,
            None,
            Response(
                {"error": "Las coordenadas tienen que ser números válidos"},
                status=status.HTTP_400_BAD_REQUEST,
            ),
        )


def _validate_public_event(evento):
    if hasattr(evento, "evento_usuario"):
        return Response(
            {"error": "Este evento requiere validación QR."},
            status=status.HTTP_400_BAD_REQUEST,
        )
    return None


def _validate_event_location(evento):
    if (
        not evento.ubicacion
        or evento.ubicacion.latitud is None
        or evento.ubicacion.longitud is None
    ):
        return Response(
            {"error": "El evento no tiene ubicación registrada."},
            status=status.HTTP_400_BAD_REQUEST,
        )
    return None


def _validate_event_time_window(evento, today):
    if evento.es_permanente:
        return None

    # Bypass para fechas wildcard/sentinel (año > 2100, ej. 9999).
    # Mismo criterio que _is_fecha_valida(). El frontend usa _hasWildcardDate()
    # con el mismo umbral; aquí alineamos la validación del backend.
    if evento.fecha_inicio and evento.fecha_inicio.year > 2100:
        return None

    margin_days = timedelta(days=1)

    if evento.fecha_inicio and today < (evento.fecha_inicio - margin_days):
        return Response(
            FUERA_DE_VENTANA_HORARIA_ERROR,
            status=status.HTTP_400_BAD_REQUEST,
        )

    if evento.fecha_fin and today > (evento.fecha_fin + margin_days):
        return Response(
            FUERA_DE_VENTANA_HORARIA_ERROR,
            status=status.HTTP_400_BAD_REQUEST,
        )

    if (
        evento.fecha_inicio
        and not evento.fecha_fin
        and today > (evento.fecha_inicio + margin_days)
    ):
        return Response(
            FUERA_DE_VENTANA_HORARIA_ERROR,
            status=status.HTTP_400_BAD_REQUEST,
        )

    return None


def _validate_event_distance(evento, user_lat, user_lon):
    distancia = haversine_distance(
        float(evento.ubicacion.latitud),
        float(evento.ubicacion.longitud),
        user_lat,
        user_lon,
    )

    if distancia > settings.GEOLOCATION_MAX_DISTANCE_METERS:
        return Response(
            {
                "error": f"Demasiado lejos ({int(distancia)}m). Debes estar a menos de "
                f"{settings.GEOLOCATION_MAX_DISTANCE_METERS}m."
            },
            status=status.HTTP_400_BAD_REQUEST,
        )

    return None


@api_view(["POST"])
@permission_classes([IsAuthenticated])
def add_event_to_calendar(request, evento_id):
    try:
        evento = Evento.objects.get(pk=evento_id)
    except Evento.DoesNotExist:
        return JsonResponse(EVENTO_NO_ENCONTRADO_ERROR, status=404)

    if not _is_fecha_valida(evento.fecha_inicio):
        return JsonResponse(
            {"error": "El evento no tiene fecha válida o ya ha pasado."}, status=400
        )

    creds = _get_valid_credentials(request.user)
    if creds is None:
        return JsonResponse(
            {"error": "No tienes Google Calendar conectado.", "auth_url": "/api/google/auth/"},
            status=401,
        )

    event_body = _build_google_event_body(evento)

    try:
        created = _insert_google_calendar_event(creds, event_body)
    except HttpError as exc:
        created, error_response = _handle_calendar_http_error(request, exc, event_body, creds)
        if error_response is not None:
            return error_response
    except Exception as e:
        print(f"Error inesperado: {type(e).__name__}: {e}")
        return JsonResponse({"error": str(e)}, status=500)

    return JsonResponse(
        {
            "message": "Evento añadido al calendario.",
            "calendar_event_id": created.get("id"),
            "calendar_link": created.get("htmlLink"),
        },
        status=201,
    )


# --- NUEVAS VISTAS PARA EL FLUJO HÍBRIDO DE ASISTENCIA ---


class PaseEntradaView(APIView):
    """
    Genera y devuelve el token QR temporal para eventos privados.
    POST /eventos/<id>/pase/
    """

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        try:
            evento = Evento.objects.get(pk=pk)

            # Verificar que el evento es privado
            if not hasattr(evento, "evento_usuario"):
                return Response(
                    {
                        "error": "Este evento no es privado. "
                        "Utiliza la validación por geolocalización."
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

            # Verificar que el usuario esté apuntado
            asistencia = Asistencia.objects.get(user=request.user, evento=evento)

            if asistencia.status == "completada":
                return Response(
                    {"message": "Asistencia ya completada"}, status=status.HTTP_400_BAD_REQUEST
                )

            if asistencia.status != "registrada":
                return Response(
                    {"error": "No estás registrado para asistir a este evento"},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            # Generar UUID y calcular expiración
            nuevo_token = uuid.uuid4()
            expira_en = timezone.now() + timedelta(minutes=10)

            # Guardar en BD
            asistencia.qr_token = nuevo_token
            asistencia.qr_token_expires_at = expira_en
            asistencia.save()

            # Devolver el token al frontend
            return Response(
                {"qr_token": str(nuevo_token), "expires_at": expira_en.isoformat()},
                status=status.HTTP_200_OK,
            )

        except Evento.DoesNotExist:
            return Response(EVENTO_NO_ENCONTRADO_ERROR, status=status.HTTP_404_NOT_FOUND)
        except Asistencia.DoesNotExist:
            return Response(
                {"error": "No estás apuntado a este evento"}, status=status.HTTP_404_NOT_FOUND
            )


class ValidarAsistenciaView(APIView):
    """
    Validación de eventos privados vía QR. Solo el organizador puede validar.
    POST /eventos/<id>/validar-asistencia/
    """

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        qr_token = request.data.get("qr_token")
        if not qr_token:
            return Response(
                {"error": "Se requiere el qr_token en el body"}, status=status.HTTP_400_BAD_REQUEST
            )

        try:
            evento = Evento.objects.get(pk=pk)

            # Verificación: ¿es este evento privado y el usuario actual es el creador?
            if (
                not hasattr(evento, "evento_usuario")
                or evento.evento_usuario.creador != request.user
            ):
                return Response(
                    {"error": "No tienes permiso para validar asistencia en este evento"},
                    status=status.HTTP_403_FORBIDDEN,
                )

            asistencia = Asistencia.objects.get(evento=evento, qr_token=qr_token)

            if asistencia.status == "completada":
                return Response(
                    {"message": "La asistencia ya fue validada anteriormente"},
                    status=status.HTTP_200_OK,
                )

            # Verificar expiración
            if asistencia.qr_token_expires_at and timezone.now() > asistencia.qr_token_expires_at:
                return Response(
                    {"error": "El token QR ha caducado. El usuario debe generar uno nuevo."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            # Validamos
            asistencia.status = "completada"
            asistencia.validation_method = "qr"
            asistencia.validated_at = timezone.now()
            asistencia.save()

            ubicacion = evento.ubicacion
            return Response(
                {
                    "message": "Asistencia validada correctamente vía QR",
                    "asistente": asistencia.user.email,
                    "comarca": ubicacion.comarca if ubicacion else None,
                    "es_comarca_valida": ubicacion.es_comarca_valida() if ubicacion else False,
                },
                status=status.HTTP_200_OK,
            )

        except Evento.DoesNotExist:
            return Response(EVENTO_NO_ENCONTRADO_ERROR, status=status.HTTP_404_NOT_FOUND)
        except Asistencia.DoesNotExist:
            return Response(
                {"error": "Token QR inválido o no pertenece a un asistente de este evento"},
                status=status.HTTP_404_NOT_FOUND,
            )


class CheckInGPSView(APIView):
    """
    Validación de eventos públicos vía Geolocalización.
    POST /eventos/<id>/attendance/checkin/
    """

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        user_lat, user_lon, error_response = _parse_user_coordinates(request)
        if error_response is not None:
            return error_response

        try:
            evento = Evento.objects.get(pk=pk)
        except Evento.DoesNotExist:
            return Response(EVENTO_NO_ENCONTRADO_ERROR, status=status.HTTP_404_NOT_FOUND)

        error_response = _validate_public_event(evento)
        if error_response is not None:
            return error_response

        error_response = _validate_event_location(evento)
        if error_response is not None:
            return error_response

        error_response = _validate_event_time_window(evento, timezone.now().date())
        if error_response is not None:
            return error_response

        error_response = _validate_event_distance(evento, user_lat, user_lon)
        if error_response is not None:
            return error_response

        asistencia, _ = Asistencia.objects.get_or_create(user=request.user, evento=evento)
        if asistencia.status == "completada":
            return Response(
                {"error": "Ya has validado tu asistencia."}, status=status.HTTP_409_CONFLICT
            )

        asistencia.status = "completada"
        asistencia.validation_method = "geolocation"
        asistencia.validated_at = timezone.now()
        asistencia.save()

        ubicacion = evento.ubicacion
        comarca = ubicacion.comarca if ubicacion else None

        return Response(
            {
                "message": "Asistencia confirmada.",
                "comarca": comarca,
                "es_comarca_valida": ubicacion.es_comarca_valida() if ubicacion else False,
            },
            status=status.HTTP_200_OK,
        )


class AsistenciaListCreateView(generics.ListCreateAPIView):
    """
    POST /api/eventos/asistencias/
    GET /api/eventos/asistencias/
    Permite registrarse en un evento o listar las asistencias del usuario.
    """

    serializer_class = AsistenciaSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Asistencia.objects.filter(user=self.request.user).select_related("evento")

    def perform_create(self, serializer):
        evento_id = self.request.data.get("evento")
        evento = get_object_or_404(Evento, pk=evento_id)

        # Si el evento es privado, verificar si tiene solicitud aceptada
        if hasattr(evento, "evento_usuario") and evento.evento_usuario.visibilidad == "privado":
            solicitud = SolicitudAcceso.objects.filter(
                evento_usuario=evento.evento_usuario,
                solicitante=self.request.user,
                estado="aceptada",
            ).first()
            if not solicitud:
                raise PermissionDenied(
                    "Debes solicitar acceso y ser aceptado antes de "
                    "registrarte en este evento privado."
                )

        serializer.save(user=self.request.user, status="registrada")


class AsistenciaDetailView(generics.RetrieveUpdateDestroyAPIView):
    """
    GET /api/eventos/asistencias/<evento_id>/
    PATCH /api/eventos/asistencias/<evento_id>/
    DELETE /api/eventos/asistencias/<evento_id>/
    Permite ver, actualizar (status) o eliminar la asistencia a un evento.
    """

    serializer_class = AsistenciaSerializer
    permission_classes = [IsAuthenticated]
    lookup_field = "evento_id"

    def get_queryset(self):
        return Asistencia.objects.filter(user=self.request.user)


class CancelParticipanteView(APIView):
    """
    DELETE /api/eventos-privados/<eu_id>/participantes/<solicitud_id>/
    Cancels an accepted participant: deletes Asistencia + SolicitudAcceso + sends push
    notification.
    Only the event organizer (creador) may call this endpoint.
    """

    permission_classes = [IsAuthenticated]

    def delete(self, request, eu_id, solicitud_id):
        evento_usuario = get_object_or_404(EventoUsuario, pk=eu_id)
        if evento_usuario.creador != request.user:
            return Response({"error": "Sin permiso."}, status=status.HTTP_403_FORBIDDEN)

        solicitud = get_object_or_404(
            SolicitudAcceso, pk=solicitud_id, evento_usuario=evento_usuario
        )
        if solicitud.estado != "aceptada":
            return Response(
                {"error": "Solo se pueden cancelar participantes aceptados."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        solicitante = solicitud.solicitante
        evento = evento_usuario.evento

        with transaction.atomic():
            Asistencia.objects.filter(user=solicitante, evento=evento).delete()
            solicitud.delete()

        # Notify participant (fire-and-forget)
        try:
            send_push_notification(
                user=solicitante,
                title="L'Aplec",
                body=f"Has sido eliminado del evento {evento.titulo}",
                n_type="decision",
                data={
                    "type": "participante_cancelado",
                    "evento_titulo": evento.titulo,
                    "evento_id": str(evento.id),
                },
                event=evento,
            )
        except Exception as e:
            logger.warning("Error enviando notificación de cancelación: %s", e)

        return Response(status=status.HTTP_204_NO_CONTENT)
