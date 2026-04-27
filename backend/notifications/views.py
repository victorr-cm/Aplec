from rest_framework import generics, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Notification
from .serializers import NotificationSerializer


class NotificationListView(generics.ListAPIView):
    """
    GET /api/notifications/
    Lista las notificaciones del usuario autenticado.
    """

    serializer_class = NotificationSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Notification.objects.filter(user=self.request.user)


class NotificationUpdateView(generics.UpdateAPIView):
    """
    PATCH /api/notifications/<id>/
    Permite marcar una notificación como leída.
    """

    serializer_class = NotificationSerializer
    permission_classes = [IsAuthenticated]
    lookup_field = "id"

    def get_queryset(self):
        return Notification.objects.filter(user=self.request.user)


class MarkAllAsReadView(APIView):
    """
    POST /api/notifications/mark-all-as-read/
    Marca todas las notificaciones del usuario como leídas.
    """

    permission_classes = [IsAuthenticated]

    def post(self, request):
        Notification.objects.filter(user=request.user, is_read=False).update(is_read=True)
        return Response(
            {"status": "Todas las notificaciones marcadas como leídas."},
            status=status.HTTP_200_OK,
        )
