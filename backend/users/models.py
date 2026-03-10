from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    bio = models.TextField(blank=True)
    birth_date = models.DateField(null=True, blank=True)
    location = models.CharField(max_length=100, blank=True)
    avatar = models.URLField(blank=True)

    class Meta:
        ordering = ['-date_joined']

    def __str__(self):
        return self.username
