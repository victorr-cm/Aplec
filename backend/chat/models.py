from django.conf import settings
from django.db import models

from events.models import Evento


class ChatRoom(models.Model):
    """
    Sala de chat asociada a un evento.
    Se crea automáticamente cuando alguien confirma asistencia.
    """

    evento = models.OneToOneField(
        Evento,
        on_delete=models.CASCADE,
        related_name="chat_room",
        primary_key=True,
    )
    created_at = models.DateTimeField(auto_now_add=True)
    is_active = models.BooleanField(default=True)
    readonly_after = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = "chat_rooms"
        verbose_name = "Chat Room"
        verbose_name_plural = "Chat Rooms"

    def __str__(self):
        return f"Chat: {self.evento.titulo[:50]}"


class ChatMessage(models.Model):
    """
    Mensaje individual en un chat de evento.
    """

    room = models.ForeignKey(
        ChatRoom,
        on_delete=models.CASCADE,
        related_name="messages",
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="chat_messages",
    )
    content = models.TextField(max_length=500)
    created_at = models.DateTimeField(auto_now_add=True)
    is_deleted = models.BooleanField(default=False)
    deleted_at = models.DateTimeField(null=True, blank=True)
    deleted_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="deleted_messages",
    )

    class Meta:
        db_table = "chat_messages"
        ordering = ["created_at"]
        indexes = [
            models.Index(fields=["room", "created_at"]),
            models.Index(fields=["room", "-created_at"]),
        ]

    def __str__(self):
        return f"{self.user.email}: {self.content[:30]}"


class ChatParticipant(models.Model):
    """
    Rastrea la participación de un usuario en un chat.
    Útil para tracking de mensajes no leídos y preferencias.
    """

    room = models.ForeignKey(
        ChatRoom,
        on_delete=models.CASCADE,
        related_name="participants",
    )
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="chat_participations",
    )
    last_read_at = models.DateTimeField(auto_now_add=True)
    is_muted = models.BooleanField(default=False)
    joined_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = "chat_participants"
        unique_together = [["room", "user"]]
        indexes = [
            models.Index(fields=["user", "last_read_at"]),
        ]

    def __str__(self):
        return f"{self.user.email} in {self.room}"


class MessageReport(models.Model):
    """
    Reporte de un mensaje inapropiado.
    """

    REASON_CHOICES = [
        ("spam", "Spam"),
        ("offensive", "Ofensivo"),
        ("harassment", "Acoso"),
        ("inappropriate", "Contenido inapropiado"),
        ("other", "Otro"),
    ]

    STATUS_CHOICES = [
        ("pending", "Pendiente"),
        ("reviewed", "Revisado"),
        ("action_taken", "Acción tomada"),
        ("dismissed", "Descartado"),
    ]

    message = models.ForeignKey(
        ChatMessage,
        on_delete=models.CASCADE,
        related_name="reports",
    )
    reporter = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="message_reports",
    )
    reason = models.CharField(max_length=20, choices=REASON_CHOICES)
    details = models.TextField(blank=True, default="")
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="pending")
    created_at = models.DateTimeField(auto_now_add=True)
    reviewed_at = models.DateTimeField(null=True, blank=True)
    reviewed_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="reviewed_reports",
    )

    class Meta:
        db_table = "message_reports"
        unique_together = [["message", "reporter"]]
        ordering = ["-created_at"]

    def __str__(self):
        return f"Report by {self.reporter.email} - {self.reason}"
