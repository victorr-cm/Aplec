from django.contrib import admin

from .models import FCMDevice, Notification, UserNotificationSetting


@admin.register(Notification)
class NotificationAdmin(admin.ModelAdmin):
    list_display = ("user", "type", "is_read", "created_at")
    list_filter = ("type", "is_read", "created_at")
    search_fields = ("user__email", "message")
    ordering = ["-created_at"]


@admin.register(FCMDevice)
class FCMDeviceAdmin(admin.ModelAdmin):
    list_display = ["user", "device_id", "active", "created_at"]
    list_filter = ["active"]
    search_fields = ["user__email", "device_id"]
    readonly_fields = ["registration_id", "created_at", "updated_at"]
    ordering = ["-created_at"]


@admin.register(UserNotificationSetting)
class UserNotificationSettingAdmin(admin.ModelAdmin):
    list_display = ["user", "solicitud", "recordatorio", "decision", "chat", "inactividad"]
    search_fields = ["user__email"]
