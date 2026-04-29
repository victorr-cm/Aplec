from django.conf import settings
from django.db import models


class Badge(models.Model):
    CATEGORY_CHOICES = [
        ("musica", "Música"),
        ("deporte", "Deporte"),
        ("gastronomia", "Gastronomía"),
        ("cultura", "Cultura"),
        ("fiesta", "Fiesta"),
        ("otros", "Otros"),
    ]

    LEVEL_CHOICES = [
        ("bronce", "Bronce"),
        ("plata", "Plata"),
        ("oro", "Oro"),
    ]

    name = models.CharField(max_length=100)
    description = models.TextField()
    category = models.CharField(max_length=50, choices=CATEGORY_CHOICES)
    level = models.CharField(max_length=10, choices=LEVEL_CHOICES)
    required_events = models.PositiveIntegerField()
    icon_url = models.URLField(max_length=500, blank=True, null=True)
    icon_locked_url = models.URLField(max_length=500, blank=True, null=True)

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
