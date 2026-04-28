from django.urls import path

from .views import (
    FCMDeviceRegisterView,
    MarkAllAsReadView,
    NotificationListView,
    NotificationUpdateView,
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
]
