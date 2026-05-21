from django.conf import settings
from django.db import models


class Categoria(models.Model):
    nombre = models.CharField(max_length=100, unique=True)
    activa = models.BooleanField(default=True)

    def __str__(self):
        return self.nombre


class Ubicacion(models.Model):
    latitud = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    longitud = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    ciudad = models.CharField(max_length=100, blank=True, default="")
    direccion = models.CharField(max_length=255, blank=True, default="")
    codigo_postal = models.CharField(max_length=100, blank=True, default="")
    comarca = models.CharField(max_length=100, blank=True, default="")
    municipio = models.CharField(max_length=100, blank=True, default="")
    region = models.CharField(max_length=100, blank=True, default="")
    venue = models.CharField(max_length=255, blank=True, default="")
    email = models.EmailField(blank=True, null=True)
    telefono = models.CharField(max_length=100, blank=True, default="")

    class Meta:
        indexes = [
            models.Index(fields=["ciudad"], name="events_ubicacion_ciudad_idx"),
            models.Index(fields=["comarca"], name="events_ubicacion_comarca_idx"),
        ]

    def comarca_desde_coordenadas(self):
        from .utils.comarcas import resolve_comarca_desde_ubicacion

        return resolve_comarca_desde_ubicacion(self)

    def es_comarca_valida(self):
        from .utils.comarcas import es_comarca_valida as coordenadas_en_comarca_valida

        if self.latitud is None or self.longitud is None:
            return False
        return coordenadas_en_comarca_valida(float(self.latitud), float(self.longitud))

    def __str__(self):
        # Django Admin llama a `str(obj)`; nunca debe devolver None.
        # Algunos registros vienen con `ciudad=NULL` (por el import), por eso aquí normalizamos.
        parts = []
        if self.venue:
            parts.append(str(self.venue))
        if self.ciudad:
            parts.append(str(self.ciudad))

        if parts:
            return " - ".join(parts)

        # Fallbacks: intenta devolver algún identificador legible.
        for field_value in (
            self.direccion,
            self.codigo_postal,
            self.comarca,
            self.municipio,
            self.region,
        ):
            if field_value:
                return str(field_value)

        return "Ubicacion"


class Evento(models.Model):
    ubicacion = models.ForeignKey(
        Ubicacion,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="eventos",
    )
    categorias = models.ManyToManyField(Categoria, blank=True, related_name="eventos")
    tipo = models.CharField(max_length=50, default="api")
    titulo = models.CharField(max_length=500)
    subtitulo = models.CharField(max_length=500, blank=True, default="")
    descripcion = models.TextField(blank=True, default="")
    precio_entrada = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    url_web = models.URLField(max_length=2000, blank=True, null=True)  # web oficial del evento
    url_entrades = models.URLField(
        max_length=2000, blank=True, null=True
    )  # URL de compra de entradas
    nom_boto_entrades = models.CharField(
        max_length=255, blank=True, default=""
    )  # texto del botón de compra (anticpades, abonament... lo pone en el dataset si lo queremos)
    horario = models.TextField(blank=True, default="")
    es_gratuito = models.BooleanField(default=False)
    es_permanente = models.BooleanField(default=False)
    ocultar_fechas = models.BooleanField(
        default=False
    )  # eventos permanentes sin fechas concretas, util para el frontend
    modalidad = models.CharField(max_length=255, blank=True, default="")
    fecha_inicio = models.DateField(null=True, blank=True)
    fecha_fin = models.DateField(null=True, blank=True)
    fecha_fin_aproximada = models.BooleanField(default=False)
    url_activitat = models.URLField(max_length=2000, blank=True, null=True)
    imagen_url = models.URLField(max_length=2000, blank=True, null=True)
    imagen_app_url = models.URLField(
        max_length=2000, blank=True, null=True
    )  # imagen optimizada para móvil
    imagen = models.ImageField(upload_to="eventos/privados/", null=True, blank=True)
    video_url = models.URLField(max_length=2000, blank=True, null=True)
    es_destacada = models.BooleanField(
        default=False
    )  # eventos marcados como destacados para mostrar eninicio si queremos tener una
    activo = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        indexes = [
            models.Index(fields=["fecha_inicio"], name="events_evento_fecha_inicio_idx"),
            models.Index(
                fields=["activo", "fecha_inicio"],
                name="events_evento_activo_fecha_idx",
            ),
        ]

    def __str__(self):
        return self.titulo


class EventoDataset(models.Model):
    evento = models.OneToOneField(Evento, on_delete=models.CASCADE, related_name="dataset")
    external_id = models.CharField(max_length=100, unique=True)
    url_original = models.URLField(max_length=2000, blank=True, null=True)
    raw_data = models.JSONField(blank=True, null=True)
    importado_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.external_id


class EventoUsuario(models.Model):
    evento = models.OneToOneField(
        Evento,
        on_delete=models.CASCADE,
        related_name="evento_usuario",
    )
    creador = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="eventos",
    )
    visibilidad = models.CharField(max_length=100, blank=True, default="")
    estado_moderacion = models.CharField(max_length=100, blank=True, default="")
    max_participantes = models.IntegerField(default=1)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.evento} - {self.creador}"


class SolicitudAcceso(models.Model):
    ESTADOS = [
        ("pendiente", "Pendiente"),
        ("aceptada", "Aceptada"),
        ("rechazada", "Rechazada"),
    ]

    evento_usuario = models.ForeignKey(
        EventoUsuario, on_delete=models.CASCADE, related_name="solicitudes"
    )
    solicitante = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="solicitudes_enviadas"
    )
    estado = models.CharField(max_length=20, choices=ESTADOS, default="pendiente")

    created_at = models.DateTimeField(auto_now_add=True)
    responded_at = models.DateTimeField(null=True, blank=True)

    token_qr = models.UUIDField(null=True, blank=True, unique=True, db_index=True)
    token_qr_usado = models.BooleanField(default=False)

    class Meta:
        unique_together = ("evento_usuario", "solicitante")

    def __str__(self):
        return f"{self.solicitante} -> {self.evento_usuario.evento.titulo} ({self.estado})"


class Asistencia(models.Model):
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="asistencias",
    )
    evento = models.ForeignKey(
        Evento,
        on_delete=models.CASCADE,
        related_name="asistentes",
    )

    created_at = models.DateTimeField(auto_now_add=True)

    status = models.CharField(
        max_length=20,
        choices=[
            ("registrada", "Registrada"),
            ("completada", "Completada"),
            ("fallida", "Fallida"),
        ],
        default="registrada",
    )
    validation_method = models.CharField(
        max_length=15,
        choices=[("qr", "QR"), ("geolocation", "Geolocalización")],
        blank=True,
        default="",
    )
    validated_at = models.DateTimeField(null=True, blank=True)

    qr_token = models.UUIDField(null=True, blank=True, unique=True)
    qr_token_expires_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        unique_together = ("user", "evento")
        verbose_name_plural = "Asistencias"

    def __str__(self):
        return f"{self.user.email} -> {self.evento.titulo} ({self.status})"


class EventoGuardado(models.Model):
    usuario = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="eventos_guardados"
    )
    evento = models.ForeignKey(Evento, on_delete=models.CASCADE, related_name="guardado_por")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = (
            "usuario",
            "evento",
        )  # un usuario no puede guardar el mismo evento dos veces

    def __str__(self):
        return f"{self.usuario} → {self.evento.titulo}"


class GoogleCalendarToken(models.Model):
    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="google_calendar_token",
    )
    access_token = models.TextField()
    refresh_token = models.TextField(blank=True, default="")
    token_uri = models.CharField(
        max_length=255,
        default="https://oauth2.googleapis.com/token",
    )
    client_id = models.CharField(max_length=255)
    client_secret = models.CharField(max_length=255)
    scopes = models.TextField()  # JSON list of scopes
    expiry = models.DateTimeField(blank=True, null=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "Google Calendar Token"
        verbose_name_plural = "Google Calendar Tokens"

    def __str__(self):
        return f"GoogleCalendarToken({self.user})"
