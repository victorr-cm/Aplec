from django.contrib import admin

from .models import Badge, UserBadge


@admin.register(Badge)
class BadgeAdmin(admin.ModelAdmin):
    list_display = ["name", "category", "level", "required_events", "is_special"]
    list_filter = ["category", "level", "is_special"]
    search_fields = ["name", "description"]


@admin.register(UserBadge)
class UserBadgeAdmin(admin.ModelAdmin):
    list_display = ["user", "badge", "earned_at"]
    list_filter = ["badge__category", "badge__level", "earned_at"]
    search_fields = ["user__email", "badge__name"]
    ordering = ["-earned_at"]
    readonly_fields = ["earned_at"]
