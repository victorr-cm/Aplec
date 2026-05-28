from django.conf import settings
from django.db import models


class Badge(models.Model):
    CATEGORY_CHOICES = [
        ("musica", "Música"),
        ("teatre", "Teatre"),
        ("dansa", "Dansa"),
        ("cinema", "Cinema"),
        ("museus i patrimoni", "Museus i patrimoni"),
        ("gastronomia", "Gastronomia"),
        ("esports i natura", "Esports i natura"),
        ("tradicions i cultura popular", "Tradicions i cultura popular"),
        ("infantil i familiar", "Infantil i familiar"),
        ("literatura", "Literatura"),
        ("exposicions", "Exposicions"),
        ("altres", "Altres"),
    ]

    LEVEL_CHOICES = [
        ("bronce", "Bronce"),
        ("plata", "Plata"),
        ("oro", "Oro"),
    ]

    CONDITION_TYPE_CHOICES = [
        ("racha_fines_semana", "Racha de fines de semana"),
        ("evento_madrugada", "Evento de madrugada"),
        ("n_comarcas", "Número de comarcas"),
    ]

    name = models.CharField(max_length=100)
    description = models.TextField()
    category = models.CharField(max_length=50, choices=CATEGORY_CHOICES)
    level = models.CharField(max_length=10, choices=LEVEL_CHOICES)
    required_events = models.PositiveIntegerField(default=0)
    icon_url = models.URLField(max_length=500, blank=True, null=True)
    icon_locked_url = models.URLField(max_length=500, blank=True, null=True)

    # Campos para insignias especiales
    is_special = models.BooleanField(default=False)
    condition_type = models.CharField(
        max_length=50, choices=CONDITION_TYPE_CHOICES, blank=True, default=""
    )
    condition_value = models.JSONField(default=dict, blank=True)

    users = models.ManyToManyField(
        settings.AUTH_USER_MODEL, through="UserBadge", related_name="badges"
    )

    def __str__(self):
        return f"{self.name} ({self.get_category_display()} - {self.get_level_display()})"


class UserBadge(models.Model):
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="user_badges"
    )
    badge = models.ForeignKey(Badge, on_delete=models.CASCADE, related_name="awarded_to")
    earned_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ("user", "badge")

    def __str__(self):
        return f"{self.user.email} - {self.badge.name}"
