from rest_framework import generics, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import FCMDevice, Notification
from .serializers import NotificationEsSerializer, NotificationSerializer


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


class NotificationEsListView(generics.ListAPIView):
    """
    GET /api/notificaciones/
    Lista las notificaciones del usuario con nombres de campo en español.
    """

    serializer_class = NotificationEsSerializer
    permission_classes = [IsAuthenticated]
    pagination_class = None

    def get_queryset(self):
        return Notification.objects.filter(user=self.request.user).order_by("-created_at")


class NotificationEsUpdateView(generics.UpdateAPIView):
    """
    PATCH /api/notificaciones/<id>/
    Permite marcar una notificación como leída (campo 'leida').
    """

    serializer_class = NotificationEsSerializer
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


class FCMDeviceRegisterView(APIView):
    """
    POST /api/notifications/dispositivo/
    Registra o actualiza el token FCM del dispositivo del usuario autenticado.
    """

    permission_classes = [IsAuthenticated]

    def post(self, request):
        registration_id = request.data.get("registration_id")
        device_id = request.data.get("device_id", "")

        if not registration_id:
            return Response(
                {"error": "registration_id es obligatorio."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        _device, created = FCMDevice.objects.update_or_create(
            registration_id=registration_id,
            defaults={
                "user": request.user,
                "device_id": device_id,
                "active": True,
            },
        )

        return Response(
            {"status": "created" if created else "updated"},
            status=status.HTTP_201_CREATED if created else status.HTTP_200_OK,
        )


class UserNotificationSettingView(generics.RetrieveUpdateAPIView):
    """
    GET /api/notifications/settings/
    PATCH /api/notifications/settings/
    Permite ver y modificar las preferencias de notificación del usuario.
    """

    from .serializers import UserNotificationSettingSerializer

    serializer_class = UserNotificationSettingSerializer
    permission_classes = [IsAuthenticated]

    def get_object(self):
        from .models import UserNotificationSetting

        obj, _ = UserNotificationSetting.objects.get_or_create(user=self.request.user)
        return obj
