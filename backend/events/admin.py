from django.contrib import admin

from .models import (
    Asistencia,
    Categoria,
    Evento,
    EventoDataset,
    EventoGuardado,
    EventoUsuario,
    GoogleCalendarToken,
    SolicitudAcceso,
    Ubicacion,
)


@admin.register(Categoria)
class CategoriaAdmin(admin.ModelAdmin):
    list_display = ["nombre", "activa"]
    list_filter = ["activa"]
    search_fields = ["nombre"]


@admin.register(Ubicacion)
class UbicacionAdmin(admin.ModelAdmin):
    list_display = ["venue", "ciudad", "comarca", "municipio", "region"]
    search_fields = ["ciudad", "comarca", "municipio", "venue", "direccion"]
    list_filter = ["comarca", "region"]


@admin.register(Evento)
class EventoAdmin(admin.ModelAdmin):
    list_display = [
        "titulo",
        "tipo",
        "fecha_inicio",
        "fecha_fin",
        "activo",
        "es_destacada",
        "es_gratuito",
    ]
    list_filter = ["tipo", "activo", "es_gratuito", "es_destacada", "es_permanente"]
    search_fields = ["titulo", "descripcion"]
    filter_horizontal = ["categorias"]
    date_hierarchy = "fecha_inicio"
    ordering = ["-created_at"]
    readonly_fields = ["created_at", "updated_at"]


@admin.register(EventoDataset)
class EventoDatasetAdmin(admin.ModelAdmin):
    list_display = ["external_id", "evento", "importado_at"]
    search_fields = ["external_id", "evento__titulo"]
    readonly_fields = ["external_id", "importado_at"]
    ordering = ["-importado_at"]


@admin.register(EventoUsuario)
class EventoUsuarioAdmin(admin.ModelAdmin):
    list_display = [
        "evento",
        "creador",
        "visibilidad",
        "estado_moderacion",
        "max_participantes",
        "created_at",
    ]
    list_filter = ["visibilidad", "estado_moderacion"]
    search_fields = ["evento__titulo", "creador__email"]
    ordering = ["-created_at"]
    readonly_fields = ["created_at", "updated_at"]


@admin.register(SolicitudAcceso)
class SolicitudAccesoAdmin(admin.ModelAdmin):
    list_display = [
        "solicitante",
        "evento_usuario",
        "estado",
        "created_at",
        "responded_at",
        "token_qr_usado",
    ]
    list_filter = ["estado", "token_qr_usado"]
    search_fields = ["solicitante__email", "evento_usuario__evento__titulo"]
    ordering = ["-created_at"]
    readonly_fields = ["created_at", "responded_at", "token_qr"]


@admin.register(Asistencia)
class AsistenciaAdmin(admin.ModelAdmin):
    list_display = ["user", "evento", "status", "validation_method", "validated_at", "created_at"]
    list_filter = ["status", "validation_method"]
    search_fields = ["user__email", "evento__titulo"]
    ordering = ["-created_at"]
    readonly_fields = ["created_at", "qr_token", "qr_token_expires_at"]


@admin.register(EventoGuardado)
class EventoGuardadoAdmin(admin.ModelAdmin):
    list_display = ["usuario", "evento", "created_at"]
    search_fields = ["usuario__email", "evento__titulo"]
    ordering = ["-created_at"]
    readonly_fields = ["created_at"]


@admin.register(GoogleCalendarToken)
class GoogleCalendarTokenAdmin(admin.ModelAdmin):
    list_display = ["user"]
    search_fields = ["user__email"]
    readonly_fields = ["access_token", "refresh_token", "client_id", "client_secret"]
