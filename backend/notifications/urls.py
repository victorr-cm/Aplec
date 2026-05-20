from django.urls import path

from .views import (
    FCMDeviceRegisterView,
    MarkAllAsReadView,
    NotificationEsListView,
    NotificationEsUpdateView,
    NotificationListView,
    NotificationUpdateView,
    UserNotificationSettingView,
)

urlpatterns = [
    path("notifications/", NotificationListView.as_view(), name="notification-list"),
    path(
        "notifications/<int:id>/",
        NotificationUpdateView.as_view(),
        name="notification-update",
    ),
    path(
        "notifications/mark-all-as-read/",
        MarkAllAsReadView.as_view(),
        name="mark-all-notifications-as-read",
    ),
    path(
        "notifications/dispositivo/",
        FCMDeviceRegisterView.as_view(),
        name="fcm-device-register",
    ),
    path(
        "notifications/settings/",
        UserNotificationSettingView.as_view(),
        name="user-notification-settings",
    ),
    # Spanish aliases for Flutter frontend (CAP-6)
    path("notificaciones/", NotificationEsListView.as_view(), name="notificaciones-es-list"),
    path(
        "notificaciones/<int:id>/",
        NotificationEsUpdateView.as_view(),
        name="notificaciones-es-update",
    ),
]
