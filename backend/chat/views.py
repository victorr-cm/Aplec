from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer

from django.shortcuts import get_object_or_404
from django.utils import timezone

from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from .models import ChatMessage, ChatParticipant, ChatRoom, MessageReport
from .permissions import user_can_access_chat_sync, user_can_moderate_chat_sync
from .serializers import ChatMessageSerializer, MessageReportSerializer


class ChatViewSet(viewsets.ReadOnlyModelViewSet):
    """
    ViewSet para operaciones REST del chat.
    - GET  /api/chat/{evento_id}/messages/         — Historial con paginación
    - GET  /api/chat/{evento_id}/unread-count/     — Contador de no leídos
    - POST /api/chat/messages/{message_id}/report/ — Reportar mensaje
    - DELETE /api/chat/messages/{message_id}/      — Eliminar mensaje
    """

    permission_classes = [IsAuthenticated]
    serializer_class = ChatMessageSerializer

    def get_queryset(self):
        return ChatMessage.objects.none()

    @action(detail=False, methods=["get"], url_path=r"(?P<evento_id>\d+)/messages")
    def messages(self, request, evento_id=None):
        if not user_can_access_chat_sync(request.user, evento_id):
            return Response(
                {"detail": "No tienes acceso a este chat."},
                status=status.HTTP_403_FORBIDDEN,
            )

        room = get_object_or_404(ChatRoom, evento_id=evento_id)

        limit = int(request.query_params.get("limit", 50))
        before_id = request.query_params.get("before")

        qs = (
            ChatMessage.objects.filter(room=room, is_deleted=False)
            .select_related("user")
            .order_by("-created_at")
        )
        if before_id:
            qs = qs.filter(id__lt=before_id)
        qs = qs[:limit]

        serializer = self.get_serializer(qs, many=True)
        return Response(
            {
                "messages": list(reversed(serializer.data)),
                "has_more": len(serializer.data) == limit,
                "can_moderate": user_can_moderate_chat_sync(request.user, evento_id),
            }
        )

    @action(detail=False, methods=["get"], url_path=r"(?P<evento_id>\d+)/unread-count")
    def unread_count(self, request, evento_id=None):
        if not user_can_access_chat_sync(request.user, evento_id):
            return Response({"count": 0})

        room = get_object_or_404(ChatRoom, evento_id=evento_id)
        participant = ChatParticipant.objects.filter(room=room, user=request.user).first()

        if not participant:
            return Response({"count": 0})

        unread_count = (
            ChatMessage.objects.filter(
                room=room,
                created_at__gt=participant.last_read_at,
                is_deleted=False,
            )
            .exclude(user=request.user)
            .count()
        )
        return Response({"count": unread_count})

    @action(detail=False, methods=["post"], url_path=r"messages/(?P<message_id>\d+)/report")
    def report_message(self, request, message_id=None):
        message = get_object_or_404(ChatMessage, id=message_id)

        if not user_can_access_chat_sync(request.user, message.room.evento_id):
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
        message = get_object_or_404(ChatMessage, id=message_id)
        evento_id = message.room.evento_id

        is_own_message = message.user == request.user
        is_moderator = user_can_moderate_chat_sync(request.user, evento_id)

        if not (is_own_message or is_moderator):
            return Response(
                {"detail": "No tienes permisos para eliminar este mensaje."},
                status=status.HTTP_403_FORBIDDEN,
            )

        message.is_deleted = True
        message.deleted_at = timezone.now()
        message.deleted_by = request.user
        message.save()

        channel_layer = get_channel_layer()
        async_to_sync(channel_layer.group_send)(
            f"chat_{evento_id}",
            {"type": "message_deleted", "message_id": message.id},
        )

        return Response(
            {"detail": "Mensaje eliminado correctamente."},
            status=status.HTTP_200_OK,
        )
