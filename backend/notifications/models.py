from django.conf import settings
from django.db import models


class Notification(models.Model):
    TYPE_CHOICES = [
        ("solicitud", "Solicitud"),
        ("recordatorio", "Recordatorio"),
        ("decision", "Decisión"),
        ("chat", "Mensaje de chat"),
        ("inactividad", "Inactividad"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="notifications",
    )
    type = models.CharField(max_length=20, choices=TYPE_CHOICES)
    message = models.TextField()
    event = models.ForeignKey("events.Evento", on_delete=models.SET_NULL, null=True, blank=True)
    is_read = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.user.email} - {self.type} - {self.created_at}"


class FCMDevice(models.Model):
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="fcm_devices",
    )
    registration_id = models.TextField(unique=True)
    device_id = models.CharField(max_length=255, blank=True, default="")
    active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.email} - {self.registration_id[:20]}..."


class UserNotificationSetting(models.Model):
    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="notification_settings",
    )
    # Preferencias (True = activado, False = silenciado)
    solicitud = models.BooleanField(default=True, verbose_name="Alertas de solicitudes")
    recordatorio = models.BooleanField(default=True, verbose_name="Alertas de recordatorios")
    decision = models.BooleanField(default=True, verbose_name="Alertas de decisiones")
    chat = models.BooleanField(default=True, verbose_name="Alertas de chat")
    inactividad = models.BooleanField(default=True, verbose_name="Alertas de inactividad")

    class Meta:
        verbose_name = "Ajuste de notificación de usuario"
        verbose_name_plural = "Ajustes de notificación de usuarios"

    def __str__(self):
        return f"Ajustes de {self.user.email}"
