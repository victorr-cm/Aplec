from django.contrib import admin
from django.utils import timezone

from .models import ChatMessage, ChatParticipant, ChatRoom, MessageReport


@admin.register(ChatRoom)
class ChatRoomAdmin(admin.ModelAdmin):
    list_display = ["evento", "created_at", "is_active", "readonly_after"]
    list_filter = ["is_active", "created_at"]
    search_fields = ["evento__titulo"]
    readonly_fields = ["created_at"]


@admin.register(ChatMessage)
class ChatMessageAdmin(admin.ModelAdmin):
    list_display = ["id", "room", "user", "content_preview", "created_at", "is_deleted"]
    list_filter = ["is_deleted", "created_at"]
    search_fields = ["content", "user__email"]
    readonly_fields = ["created_at"]

    def content_preview(self, obj):
        return obj.content[:50]

    content_preview.short_description = "Content"


@admin.register(ChatParticipant)
class ChatParticipantAdmin(admin.ModelAdmin):
    list_display = ["user", "room", "joined_at", "last_read_at", "is_muted"]
    list_filter = ["is_muted", "joined_at"]
    search_fields = ["user__email", "room__evento__titulo"]


@admin.register(MessageReport)
class MessageReportAdmin(admin.ModelAdmin):
    list_display = ["id", "message", "reporter", "reason", "status", "created_at"]
    list_filter = ["status", "reason", "created_at"]
    search_fields = ["reporter__email", "message__content"]
    readonly_fields = ["created_at"]
    actions = ["mark_reviewed", "mark_action_taken"]

    def mark_reviewed(self, request, queryset):
        queryset.update(status="reviewed", reviewed_at=timezone.now(), reviewed_by=request.user)

    mark_reviewed.short_description = "Marcar como revisado"

    def mark_action_taken(self, request, queryset):
        queryset.update(
            status="action_taken", reviewed_at=timezone.now(), reviewed_by=request.user
        )

    mark_action_taken.short_description = "Marcar acción tomada"
