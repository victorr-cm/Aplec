from django.conf import settings
from django.db import models

from events.models import Evento


class SwipeEvent(models.Model):
    DIRECTION_CHOICES = [
        ("like", "Like"),
        ("dislike", "Dislike"),
    ]

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="swipes"
    )
    event = models.ForeignKey(Evento, on_delete=models.CASCADE, related_name="swipes")
    direction = models.CharField(max_length=10, choices=DIRECTION_CHOICES)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ("user", "event")
        verbose_name = "Swipe de Evento"
        verbose_name_plural = "Swipes de Eventos"

    def __str__(self):
        return f"{self.user} {self.direction} {self.event}"
