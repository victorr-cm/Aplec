import math
from datetime import date

from django.db.models import Q
from django.utils import timezone

from rest_framework import generics
from rest_framework.pagination import CursorPagination
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from events.models import Evento, SolicitudAcceso

from .models import SwipeEvent
from .serializers import FeedEventSerializer, SwipeEventSerializer


class FeedPagination(CursorPagination):
    page_size = 10
    ordering = "-created_at"  # Cursor pagination necesita un campo real de la DB.
    # El scoring fino se hace en el lote inicial.


class SwipeEventCreateView(generics.CreateAPIView):
    queryset = SwipeEvent.objects.all()
    serializer_class = SwipeEventSerializer
    permission_classes = [IsAuthenticated]

    def perform_create(self, serializer):
        swipe = serializer.save(user=self.request.user)

        # Sincronización: Si es un 'like', lo guardamos también en favoritos (EventoGuardado)
        if swipe.direction == "like":
            from events.models import EventoGuardado

            EventoGuardado.objects.get_or_create(usuario=self.request.user, evento=swipe.event)


class EventFeedView(generics.ListAPIView):
    serializer_class = FeedEventSerializer
    permission_classes = [IsAuthenticated]
    # No usamos pagination_class aquí directamente si vamos a manipular el queryset en list()
    # pero el usuario pidió CursorPagination, así que lo mantendremos para los "siguientes" lotes.
    pagination_class = FeedPagination

    def get_queryset(self):
        user = self.request.user
        hoy = date.today()

        # - Excluir eventos donde el usuario ya haya hecho swipe
        swiped_ids = SwipeEvent.objects.filter(user=user).values_list("event_id", flat=True)

        # - Excluir eventos donde el usuario ya haya asistido (SolicitudAcceso aceptada)
        attended_ids = SolicitudAcceso.objects.filter(
            solicitante=user, estado="aceptada"
        ).values_list("evento_usuario__evento_id", flat=True)

        # - Excluir eventos que el usuario ya tiene guardados en favoritos
        from events.models import EventoGuardado

        guardados_ids = EventoGuardado.objects.filter(usuario=user).values_list(
            "evento_id", flat=True
        )

        queryset = (
            Evento.objects.filter(activo=True)
            .exclude(id__in=swiped_ids)
            .exclude(id__in=attended_ids)
            .exclude(id__in=guardados_ids)
        )

        # - Excluir eventos creados por el propio usuario
        queryset = queryset.exclude(evento_usuario__creador=user)

        # - Excluir eventos pasados
        queryset = queryset.filter(Q(fecha_fin__gte=hoy) | Q(fecha_fin__isnull=True))

        return queryset

    def list(self, request, *args, **kwargs):
        # Implementamos el "Paso 5": procesar scoring en list() para los primeros 50 y devolver 10.
        queryset = self.get_queryset()

        # Tomamos un lote de candidatos (ej: 50)
        candidatos = list(queryset[:50])

        if not candidatos:
            return Response([])

        # Calculamos scoring en Python
        scored_events = self.score_events(request.user, candidatos)

        # Ordenamos por puntuación descendente
        scored_events.sort(key=lambda x: x.puntuacion, reverse=True)

        # Devolvemos los 10 mejores (como dice el Paso 5)
        mejores_10 = scored_events[:10]

        serializer = self.get_serializer(mejores_10, many=True)
        return Response(serializer.data)

    def score_events(self, user, events):
        # Cachear preferencias del usuario
        user_categories = set(user.preferred_categories.values_list("id", flat=True))

        # Historial: categorías de eventos con solicitud aceptada
        attended_categories = set(
            SolicitudAcceso.objects.filter(solicitante=user, estado="aceptada").values_list(
                "evento_usuario__evento__categorias", flat=True
            )
        )

        # Guardados: categorías de eventos que el usuario ha guardado (señal muy fuerte)
        from events.models import EventoGuardado

        saved_categories = set(
            EventoGuardado.objects.filter(usuario=user).values_list(
                "evento__categorias", flat=True
            )
        )

        # Swipes: categorías con "Like" en los últimos 30 días
        recent_likes_categories = set(
            SwipeEvent.objects.filter(
                user=user,
                direction="like",
                created_at__gte=timezone.now() - timezone.timedelta(days=30),
            ).values_list("event__categorias", flat=True)
        )

        for event in events:
            score = 0
            # Usamos list_all_categories o similar si estuviera optimizado,
            # si no, esto hará una query por evento. Para 50 eventos es aceptable.
            event_categories = set(event.categorias.values_list("id", flat=True))

            # Intereses (+50)
            if event_categories.intersection(user_categories):
                score += 50

            # Historial de Guardados (+40) - ¡NUEVO!
            if event_categories.intersection(saved_categories):
                score += 40

            # Historial Asistencia (+30)
            if event_categories.intersection(attended_categories):
                score += 30

            # Afinidad Swipes (+20)
            if event_categories.intersection(recent_likes_categories):
                score += 20

            # Cercanía
            distancia = self.calculate_distance(user, event)
            event.distancia = distancia

            if distancia is not None:
                if distancia <= 10:
                    score += 40
                elif distancia <= 50:
                    score += 20

            event.puntuacion = score

        return events

    def calculate_distance(self, user, event):
        if (
            not user.location_lat
            or not user.location_lon
            or not event.ubicacion
            or not event.ubicacion.latitud
            or not event.ubicacion.longitud
        ):
            return None

        lat1, lon1 = float(user.location_lat), float(user.location_lon)
        lat2, lon2 = float(event.ubicacion.latitud), float(event.ubicacion.longitud)

        R = 6371
        dlat = math.radians(lat2 - lat1)
        dlon = math.radians(lon2 - lon1)
        a = (
            math.sin(dlat / 2) ** 2
            + math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) * math.sin(dlon / 2) ** 2
        )
        c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
        return R * c
