from django.contrib import admin

from .models import PasswordResetToken, User


@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = ["email", "username", "is_active", "is_staff", "created_at"]
    search_fields = ["email", "username"]
    list_filter = ["is_active", "is_staff"]
    ordering = ["-created_at"]


@admin.register(PasswordResetToken)
class PasswordResetTokenAdmin(admin.ModelAdmin):
    list_display = ["user", "is_used", "created_at", "expires_at"]
    list_filter = ["is_used"]
    search_fields = ["user__email"]
    ordering = ["-created_at"]
    readonly_fields = ["token_hash", "created_at"]
