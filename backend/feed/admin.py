from django.contrib import admin

from .models import SwipeEvent


@admin.register(SwipeEvent)
class SwipeEventAdmin(admin.ModelAdmin):
    list_display = ("user", "direction", "event", "created_at")
    list_filter = ("direction", "created_at")
    search_fields = ("user__email", "event__titulo")
    ordering = ("-created_at",)
