from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer

from django.shortcuts import get_object_or_404
from django.utils import timezone

from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from events.models import Asistencia, EventoUsuario, SolicitudAcceso

from .models import ChatMessage, ChatParticipant, ChatRoom, MessageReport
from .serializers import ChatMessageSerializer, MessageReportSerializer


class ChatViewSet(viewsets.ReadOnlyModelViewSet):
    """
    ViewSet para operaciones REST del chat.
    - GET /api/chat/{evento_id}/messages/ - Historial con paginación
    - GET /api/chat/{evento_id}/unread-count/ - Contador de no leídos
    - POST /api/chat/messages/{message_id}/report/ - Reportar mensaje
    - DELETE /api/chat/messages/{message_id}/ - Eliminar mensaje (moderador)
    """

    permission_classes = [IsAuthenticated]
    serializer_class = ChatMessageSerializer

    def get_queryset(self):
        return ChatMessage.objects.none()

    @action(detail=False, methods=["get"], url_path=r"(?P<evento_id>\d+)/messages")
    def messages(self, request, evento_id=None):
        """
        Obtiene historial de mensajes con paginación.
        Query params:
        - limit: cantidad de mensajes (default 50)
        - before: ID de mensaje (para cargar anteriores)
        """
        if not self._user_can_access(request.user, evento_id):
            return Response(
                {"detail": "No tienes acceso a este chat."},
                status=status.HTTP_403_FORBIDDEN,
            )

        room = get_object_or_404(ChatRoom, evento_id=evento_id)

        limit = int(request.query_params.get("limit", 50))
        before_id = request.query_params.get("before")

        messages = (
            ChatMessage.objects.filter(room=room, is_deleted=False)
            .select_related("user")
            .order_by("-created_at")
        )

        if before_id:
            messages = messages.filter(id__lt=before_id)

        messages = messages[:limit]

        serializer = self.get_serializer(messages, many=True)
        return Response(
            {
                "messages": list(reversed(serializer.data)),
                "has_more": len(serializer.data) == limit,
            }
        )

    @action(detail=False, methods=["get"], url_path=r"(?P<evento_id>\d+)/unread-count")
    def unread_count(self, request, evento_id=None):
        """
        Retorna cantidad de mensajes no leídos en el chat.
        """
        if not self._user_can_access(request.user, evento_id):
            return Response({"count": 0})

        room = get_object_or_404(ChatRoom, evento_id=evento_id)
        participant = ChatParticipant.objects.filter(room=room, user=request.user).first()

        if not participant:
            return Response({"count": 0})

        unread_count = (
            ChatMessage.objects.filter(
                room=room, created_at__gt=participant.last_read_at, is_deleted=False
            )
            .exclude(user=request.user)
            .count()
        )

        return Response({"count": unread_count})

    @action(detail=False, methods=["post"], url_path=r"messages/(?P<message_id>\d+)/report")
    def report_message(self, request, message_id=None):
        """
        Reporta un mensaje como inapropiado.
        """
        message = get_object_or_404(ChatMessage, id=message_id)

        if not self._user_can_access(request.user, message.room.evento_id):
            return Response(
                {"detail": "No tienes acceso a este chat."},
                status=status.HTTP_403_FORBIDDEN,
            )

        serializer = MessageReportSerializer(data=request.data)
        if serializer.is_valid():
            if MessageReport.objects.filter(message=message, reporter=request.user).exists():
                return Response(
                    {"detail": "Ya has reportado este mensaje."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            serializer.save(message=message, reporter=request.user)
            return Response(
                {"detail": "Mensaje reportado correctamente."},
                status=status.HTTP_201_CREATED,
            )

        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=False, methods=["delete"], url_path=r"messages/(?P<message_id>\d+)")
    def delete_message(self, request, message_id=None):
        """
        Elimina un mensaje (solo moderadores del evento).
        """
        message = get_object_or_404(ChatMessage, id=message_id)
        evento_id = message.room.evento_id

        if not self._user_can_moderate(request.user, evento_id):
            return Response(
                {"detail": "No tienes permisos para eliminar mensajes."},
                status=status.HTTP_403_FORBIDDEN,
            )

        message.is_deleted = True
        message.deleted_at = timezone.now()
        message.deleted_by = request.user
        message.save()

        channel_layer = get_channel_layer()
        async_to_sync(channel_layer.group_send)(
            f"chat_{evento_id}",
            {
                "type": "message_deleted",
                "message_id": message.id,
            },
        )

        return Response({"detail": "Mensaje eliminado correctamente."}, status=status.HTTP_200_OK)

    def _user_can_access(self, user, evento_id):
        """Helper para verificar acceso al chat."""
        has_asistencia = Asistencia.objects.filter(user=user, evento_id=evento_id).exists()

        if has_asistencia:
            return True

        has_accepted_request = SolicitudAcceso.objects.filter(
            solicitante=user, evento_usuario__evento_id=evento_id, estado="aceptada"
        ).exists()

        return has_accepted_request

    def _user_can_moderate(self, user, evento_id):
        """Helper para verificar permisos de moderación."""
        is_creator = EventoUsuario.objects.filter(evento_id=evento_id, creador=user).exists()

        return is_creator or user.is_staff
