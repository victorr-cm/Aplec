import json
import re
import urllib.parse
import urllib.request

from django.utils import timezone

from rest_framework import serializers

from .models import (
    Asistencia,
    Categoria,
    Evento,
    EventoDataset,
    EventoGuardado,
    EventoUsuario,
    SolicitudAcceso,
    Ubicacion,
)

EMOJI_RE = re.compile(
    "[\U0001f300-\U0001f9ff"
    "\U00002600-\U000027bf"
    "\U0000fe00-\U0000fe0f"
    "\U0001fa00-\U0001faff"
    "\U00002300-\U000023ff"
    "\U00002b50-\U00002b55"
    "\U0000200d"
    "\U0000fe0f]",
    flags=re.UNICODE,
)


class CategoriaSerializer(serializers.ModelSerializer):
    class Meta:
        model = Categoria
        fields = ["id", "nombre"]


class UbicacionSerializer(serializers.ModelSerializer):
    comarca_detectada = serializers.SerializerMethodField()
    es_comarca_valida = serializers.SerializerMethodField()

    class Meta:
        model = Ubicacion
        fields = [
            "id",
            "direccion",
            "ciudad",
            "comarca",
            "codigo_postal",
            "latitud",
            "longitud",
            "comarca_detectada",
            "es_comarca_valida",
        ]

    def get_comarca_detectada(self, obj):
        return obj.comarca_desde_coordenadas()

    def get_es_comarca_valida(self, obj):
        return obj.es_comarca_valida()


class EventoDatasetSerializer(serializers.ModelSerializer):
    class Meta:
        model = EventoDataset
        fields = ["external_id", "url_original", "raw_data", "importado_at"]


class EventoUsuarioSerializer(serializers.ModelSerializer):
    class Meta:
        model = EventoUsuario
        fields = [
            "id",
            "evento",
            "creador",
            "visibilidad",
            "estado_moderacion",
            "max_participantes",
        ]
        read_only_fields = ["creador", "estado_moderacion"]

    def validate_evento(self, value):
        if EventoUsuario.objects.filter(evento=value).exists():
            raise serializers.ValidationError(
                "Este evento ya tiene un organizador asignado.",
            )
        return value

    def validate_max_participantes(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "El número máximo de participantes debe ser mayor que cero.",
            )
        return value


class EventoListSerializer(serializers.ModelSerializer):
    """
    Serializer ligero para el listado de eventos
    tipo es un alias legible de modalidaD.
    precio es un alias de precio_entrada.
    """

    tipo = serializers.CharField(source="modalidad", read_only=True)
    es_privado = serializers.SerializerMethodField()
    ubicacion = UbicacionSerializer(read_only=True)
    categorias = CategoriaSerializer(many=True, read_only=True)
    precio = serializers.DecimalField(
        source="precio_entrada",
        max_digits=10,
        decimal_places=2,
        read_only=True,
    )

    class Meta:
        model = Evento
        fields = [
            "id",
            "tipo",
            "es_privado",
            "titulo",
            "ubicacion",
            "categorias",
            "precio",
            "es_gratuito",
            "fecha_inicio",
            "fecha_fin",
            "imagen_url",
        ]
        # Todos los campos de este serializer son de solo lectura
        # ya lo tienen declarado; el resto son campos simples del modelo que
        # nunca se escriben desde este serializer.
        read_only_fields = [
            "id",
            "titulo",
            "es_gratuito",
            "fecha_inicio",
            "fecha_fin",
            "imagen_url",
        ]

    def get_es_privado(self, obj):
        evento_usuario = getattr(obj, "evento_usuario", None)
        return bool(evento_usuario and evento_usuario.visibilidad == "privado")


class EventoDetailSerializer(serializers.ModelSerializer):
    """
    Serializer completo para el detalle de un evento.
    Incluye todos los campos del modelo más relaciones anidadas (ubicacion,
    categorias, dataset).
    """

    tipo = serializers.CharField(source="modalidad", read_only=True)
    es_privado = serializers.SerializerMethodField()
    ubicacion = UbicacionSerializer(read_only=True)
    categorias = CategoriaSerializer(many=True, read_only=True)
    precio = serializers.DecimalField(
        source="precio_entrada",
        max_digits=10,
        decimal_places=2,
        read_only=True,
    )
    dataset = EventoDatasetSerializer(read_only=True)
    imagen_url = serializers.SerializerMethodField()

    class Meta:
        model = Evento
        fields = [
            "id",
            "tipo",
            "es_privado",
            "titulo",
            "subtitulo",
            "descripcion",
            "ubicacion",
            "categorias",
            "precio",
            "es_gratuito",
            "es_permanente",
            "ocultar_fechas",
            "fecha_inicio",
            "fecha_fin",
            "fecha_fin_aproximada",
            "horario",
            "url_web",
            "url_entrades",
            "nom_boto_entrades",
            "url_activitat",
            "imagen_url",
            "imagen_app_url",
            "video_url",
            "es_destacada",
            "activo",
            "created_at",
            "updated_at",
            "dataset",
        ]
        read_only_fields = [
            "id",
            "created_at",
            "updated_at",
        ]

    def get_imagen_url(self, obj):
        if obj.imagen:
            request = self.context.get("request")
            if request:
                return request.build_absolute_uri(obj.imagen.url)
            return obj.imagen.url
        return obj.imagen_url

    def get_es_privado(self, obj):
        evento_usuario = getattr(obj, "evento_usuario", None)
        return bool(evento_usuario and evento_usuario.visibilidad == "privado")


class EventoMapaSerializer(serializers.ModelSerializer):
    lat = serializers.DecimalField(source="ubicacion.latitud", max_digits=9, decimal_places=6)
    lon = serializers.DecimalField(source="ubicacion.longitud", max_digits=9, decimal_places=6)
    comarca_detectada = serializers.SerializerMethodField()
    es_comarca_valida = serializers.SerializerMethodField()
    categorias = CategoriaSerializer(many=True, read_only=True)

    class Meta:
        model = Evento
        fields = [
            "id",
            "titulo",
            "lat",
            "lon",
            "comarca_detectada",
            "es_comarca_valida",
            "imagen_url",
            "categorias",
        ]

    def get_comarca_detectada(self, obj):
        if not obj.ubicacion:
            return None
        return obj.ubicacion.comarca_desde_coordenadas()

    def get_es_comarca_valida(self, obj):
        if not obj.ubicacion:
            return False
        return obj.ubicacion.es_comarca_valida()


class SolicitudParticipanteSerializer(serializers.ModelSerializer):
    """Serializer for listing all solicitudes of an event (CAP-2)."""

    solicitante_id = serializers.IntegerField(source="solicitante.id")
    solicitante_username = serializers.SerializerMethodField()

    def get_solicitante_username(self, obj):
        return obj.solicitante.username or obj.solicitante.email or f"#{obj.solicitante.id}"

    class Meta:
        model = SolicitudAcceso
        fields = [
            "id",
            "solicitante_id",
            "solicitante_username",
            "estado",
            "created_at",
            "token_qr_usado",
        ]
        read_only_fields = [
            "id",
            "solicitante_id",
            "solicitante_username",
            "estado",
            "created_at",
            "token_qr_usado",
        ]


class SolicitudAccesoSerializer(serializers.ModelSerializer):
    class Meta:
        model = SolicitudAcceso
        fields = ["id", "evento_usuario", "solicitante", "estado", "created_at", "responded_at"]
        read_only_fields = [
            "evento_usuario",
            "solicitante",
            "estado",
            "created_at",
            "responded_at",
        ]

    def validate(self, data):
        solicitante = self.context["request"].user
        evento_usuario = self.context["evento_usuario"]

        if evento_usuario.visibilidad != "privado":
            raise serializers.ValidationError("El evento no es privado.")

        if evento_usuario.creador == solicitante:
            raise serializers.ValidationError(
                "No puedes solicitar acceso a tu propio evento.",
            )

        if SolicitudAcceso.objects.filter(
            evento_usuario=evento_usuario,
            solicitante=solicitante,
        ).exists():
            raise serializers.ValidationError(
                "Ya has solicitado unirte a este evento.",
            )

        if evento_usuario.max_participantes:
            aceptadas = SolicitudAcceso.objects.filter(
                evento_usuario=evento_usuario,
                estado="aceptada",
            ).count()
            if aceptadas >= evento_usuario.max_participantes:
                raise serializers.ValidationError(
                    "El evento ha alcanzado el máximo de participantes.",
                )

        return data


class ResponderSolicitudPrivadaSerializer(serializers.ModelSerializer):
    class Meta:
        model = SolicitudAcceso
        fields = ["estado"]

    def validate_estado(self, value):
        if value not in ["aceptada", "rechazada"]:
            raise serializers.ValidationError("El estado debe ser 'aceptada' o 'rechazada'.")
        return value


def geocode_address_backend(direccion, municipio, codigo_postal, provincia):
    try:
        parts = [direccion, municipio, codigo_postal, provincia]
        query = ", ".join([p for p in parts if p])
        url = "https://nominatim.openstreetmap.org/search?" + urllib.parse.urlencode(
            {"q": query, "format": "json", "limit": 1}
        )
        req = urllib.request.Request(
            url, headers={"User-Agent": "AplecApp/1.0 (contact@aplec.com)"}
        )
        with urllib.request.urlopen(req, timeout=3) as response:
            data = json.loads(response.read().decode())
            if data:
                return float(data[0]["lat"]), float(data[0]["lon"])
    except Exception:
        pass
    return None, None


class EventoPrivadoCreateSerializer(serializers.Serializer):
    id = serializers.IntegerField(read_only=True)
    titulo = serializers.CharField(max_length=500, required=True, allow_blank=False)
    descripcion = serializers.CharField(required=False, allow_blank=True, default="")
    fecha_inicio = serializers.DateField(required=True)
    fecha_fin = serializers.DateField(required=False, allow_null=True)
    direccion = serializers.CharField(max_length=255, required=False, allow_blank=True)
    municipio = serializers.CharField(max_length=100, required=False, allow_blank=True)
    codigo_postal = serializers.CharField(max_length=20, required=False, allow_blank=True)
    provincia = serializers.CharField(max_length=100, required=False, allow_blank=True)
    ubicacion_lat = serializers.DecimalField(
        max_digits=9, decimal_places=6, required=False, allow_null=True
    )
    ubicacion_lon = serializers.DecimalField(
        max_digits=9, decimal_places=6, required=False, allow_null=True
    )
    max_participantes = serializers.IntegerField(required=False, default=1)
    categorias = serializers.PrimaryKeyRelatedField(
        many=True, required=False, queryset=Categoria.objects.all()
    )
    imagen = serializers.ImageField(required=False, allow_null=True)

    def validate_titulo(self, value):
        if EMOJI_RE.search(value):
            raise serializers.ValidationError("El título no puede contener emojis.")
        return value

    def validate_fecha_inicio(self, value):
        if value < timezone.now().date():
            raise serializers.ValidationError("La fecha de inicio debe ser futura o igual a hoy.")
        return value

    def validate_max_participantes(self, value):
        if value is not None and value <= 0:
            raise serializers.ValidationError("max_participantes debe ser > 0")
        return value

    def validate(self, data):
        fecha_inicio = data.get("fecha_inicio")
        fecha_fin = data.get("fecha_fin")

        if fecha_inicio and fecha_fin and fecha_fin < fecha_inicio:
            raise serializers.ValidationError(
                {"fecha_fin": "fecha_fin > fecha_inicio si se proporciona"}
            )

        # Los campos de dirección son obligatorios solo al crear
        if self.instance is None:
            for field in ["direccion", "municipio", "codigo_postal", "provincia"]:
                if not data.get(field, "").strip():
                    raise serializers.ValidationError({field: "Este campo es obligatorio."})

        return data

    def create(self, validated_data):
        user = self.context["request"].user

        direccion = validated_data.pop("direccion")
        municipio = validated_data.pop("municipio")
        codigo_postal = validated_data.pop("codigo_postal")
        provincia = validated_data.pop("provincia")
        ubicacion_lat = validated_data.pop("ubicacion_lat", None)
        ubicacion_lon = validated_data.pop("ubicacion_lon", None)
        max_participantes = validated_data.pop("max_participantes", 1)
        categorias = validated_data.pop("categorias", [])
        imagen = validated_data.pop("imagen", None)

        if ubicacion_lat is None or ubicacion_lon is None:
            lat, lon = geocode_address_backend(direccion, municipio, codigo_postal, provincia)
            if lat is not None and lon is not None:
                ubicacion_lat = lat
                ubicacion_lon = lon

        ubicacion = Ubicacion.objects.create(
            direccion=direccion,
            municipio=municipio,
            codigo_postal=codigo_postal,
            region=provincia,
            ciudad=municipio,
            latitud=ubicacion_lat,
            longitud=ubicacion_lon,
        )

        # Rellenar comarca desde coordenadas para que la gamificación pueda
        # desbloquear el badge de comarca al validar asistencia.
        from events.utils.comarcas import actualizar_comarca_desde_coordenadas

        actualizar_comarca_desde_coordenadas(ubicacion)

        if imagen is not None:
            validated_data["imagen"] = imagen

        evento = Evento.objects.create(ubicacion=ubicacion, tipo="usuario", **validated_data)

        if categorias:
            evento.categorias.set(categorias)

        EventoUsuario.objects.create(
            evento=evento, creador=user, visibilidad="privado", max_participantes=max_participantes
        )

        return evento

    def update(self, instance, validated_data):
        instance.titulo = validated_data.get("titulo", instance.titulo)
        instance.descripcion = validated_data.get("descripcion", instance.descripcion)
        instance.fecha_inicio = validated_data.get("fecha_inicio", instance.fecha_inicio)
        instance.fecha_fin = validated_data.get("fecha_fin", instance.fecha_fin)

        if "imagen" in validated_data and validated_data["imagen"] is not None:
            instance.imagen = validated_data["imagen"]

        if "categorias" in validated_data:
            instance.categorias.set(validated_data["categorias"])

        instance.save()

        if instance.ubicacion:
            ubi = instance.ubicacion
            if "direccion" in validated_data:
                ubi.direccion = validated_data["direccion"]
            if "municipio" in validated_data:
                ubi.municipio = validated_data["municipio"]
                ubi.ciudad = validated_data["municipio"]
            if "codigo_postal" in validated_data:
                ubi.codigo_postal = validated_data["codigo_postal"]
            if "provincia" in validated_data:
                ubi.region = validated_data["provincia"]

            # Si vienen ubicacion_lat/lon, usarlas.
            # Si no vienen pero ha cambiado la dirección, geocodificar por detrás.
            ubicacion_lat = validated_data.get("ubicacion_lat", None)
            ubicacion_lon = validated_data.get("ubicacion_lon", None)

            has_address_changed = any(
                f in validated_data
                for f in ["direccion", "municipio", "codigo_postal", "provincia"]
            )
            if has_address_changed:
                if ubicacion_lat is None or ubicacion_lon is None:
                    lat, lon = geocode_address_backend(
                        ubi.direccion, ubi.municipio, ubi.codigo_postal, ubi.region
                    )
                    if lat is not None and lon is not None:
                        ubicacion_lat = lat
                        ubicacion_lon = lon

            if ubicacion_lat is not None:
                ubi.latitud = ubicacion_lat
            if ubicacion_lon is not None:
                ubi.longitud = ubicacion_lon

            ubi.save()

        if "max_participantes" in validated_data:
            instance.evento_usuario.max_participantes = validated_data["max_participantes"]
            instance.evento_usuario.save()

        return instance


class EventoGuardadoSerializer(serializers.ModelSerializer):
    # Detalle del evento anidado, reutilizamos EventoListSerializer
    evento = EventoListSerializer(read_only=True)
    evento_id = serializers.PrimaryKeyRelatedField(
        queryset=Evento.objects.filter(activo=True), source="evento", write_only=True
    )

    class Meta:
        model = EventoGuardado
        fields = ["id", "evento", "evento_id", "created_at"]
        read_only_fields = ["id", "created_at"]


class HistorialAsistenciaSerializer(serializers.ModelSerializer):
    """Serializer para HistorialEventosView — basado en Asistencia con status='completada'."""

    evento_id = serializers.IntegerField(source="evento.id")
    titulo = serializers.CharField(source="evento.titulo")
    descripcion = serializers.CharField(source="evento.descripcion")
    fecha_inicio = serializers.DateField(source="evento.fecha_inicio")
    fecha_fin = serializers.DateField(source="evento.fecha_fin")
    imagen_url = serializers.SerializerMethodField()
    ubicacion = UbicacionSerializer(source="evento.ubicacion", read_only=True)
    categorias = CategoriaSerializer(source="evento.categorias", many=True, read_only=True)
    visibilidad = serializers.SerializerMethodField()
    ocultar_fechas = serializers.BooleanField(source="evento.ocultar_fechas")
    es_permanente = serializers.BooleanField(source="evento.es_permanente")
    modalidad = serializers.CharField(source="evento.modalidad")

    def get_imagen_url(self, obj):
        evento = obj.evento
        if evento.imagen:
            request = self.context.get("request")
            if request:
                return request.build_absolute_uri(evento.imagen.url)
            return evento.imagen.url
        return evento.imagen_url

    def get_visibilidad(self, obj):
        eu = getattr(obj.evento, "evento_usuario", None)
        return eu.visibilidad if eu else "publico"

    class Meta:
        model = Asistencia
        fields = [
            "id",
            "evento_id",
            "titulo",
            "descripcion",
            "fecha_inicio",
            "fecha_fin",
            "imagen_url",
            "ubicacion",
            "categorias",
            "visibilidad",
            "ocultar_fechas",
            "es_permanente",
            "modalidad",
        ]


class MisEventosSerializer(serializers.ModelSerializer):
    """Serializer para MisEventosListView — incluye detalle del evento anidado"""

    titulo = serializers.CharField(source="evento.titulo")
    descripcion = serializers.CharField(source="evento.descripcion")
    fecha_inicio = serializers.DateField(source="evento.fecha_inicio")
    fecha_fin = serializers.DateField(source="evento.fecha_fin")
    imagen_url = serializers.SerializerMethodField()

    def get_imagen_url(self, obj):
        evento = obj.evento
        if evento.imagen:
            request = self.context.get("request")
            if request:
                return request.build_absolute_uri(evento.imagen.url)
            return evento.imagen.url
        return evento.imagen_url

    ubicacion = UbicacionSerializer(source="evento.ubicacion", read_only=True)
    categorias = CategoriaSerializer(source="evento.categorias", many=True, read_only=True)
    evento_id = serializers.IntegerField(source="evento.id")

    class Meta:
        model = EventoUsuario
        fields = [
            "id",
            "evento_id",
            "titulo",
            "descripcion",
            "fecha_inicio",
            "fecha_fin",
            "imagen_url",
            "ubicacion",
            "categorias",
            "visibilidad",
            "estado_moderacion",
            "max_participantes",
            "created_at",
        ]


class AsistenciaSerializer(serializers.ModelSerializer):
    class Meta:
        model = Asistencia
        fields = [
            "id",
            "evento",
            "user",
            "status",
            "validation_method",
            "validated_at",
            "created_at",
            "qr_token",
            "qr_token_expires_at",
        ]
        read_only_fields = [
            "id",
            "user",
            "validation_method",
            "validated_at",
            "created_at",
            "qr_token",
            "qr_token_expires_at",
        ]


class AsistenciaProximoSerializer(serializers.ModelSerializer):
    """Serializer para ProximosEventosView — incluye detalle del evento anidado."""

    evento_id = serializers.IntegerField(source="evento.id")
    titulo = serializers.CharField(source="evento.titulo")
    descripcion = serializers.CharField(source="evento.descripcion")
    fecha_inicio = serializers.DateField(source="evento.fecha_inicio")
    fecha_fin = serializers.DateField(source="evento.fecha_fin")
    imagen_url = serializers.SerializerMethodField()
    ubicacion = UbicacionSerializer(source="evento.ubicacion", read_only=True)
    categorias = CategoriaSerializer(source="evento.categorias", many=True, read_only=True)
    token_qr = serializers.SerializerMethodField()
    es_privado = serializers.SerializerMethodField()
    token_qr_usado = serializers.SerializerMethodField()

    def get_imagen_url(self, obj):
        evento = obj.evento
        if evento.imagen:
            request = self.context.get("request")
            if request:
                return request.build_absolute_uri(evento.imagen.url)
            return evento.imagen.url
        return evento.imagen_url

    def get_token_qr(self, obj):
        try:
            solicitudes = obj.evento.evento_usuario.solicitudes_aceptadas_usuario
            if not solicitudes:
                return None
            token = solicitudes[0].token_qr
            return str(token) if token is not None else None
        except AttributeError:
            return None

    def get_es_privado(self, obj):
        try:
            return obj.evento.evento_usuario.visibilidad == "privado"
        except AttributeError:
            return False

    def get_token_qr_usado(self, obj):
        try:
            solicitudes = obj.evento.evento_usuario.solicitudes_aceptadas_usuario
            return bool(solicitudes and solicitudes[0].token_qr_usado)
        except AttributeError:
            return False

    class Meta:
        model = Asistencia
        fields = [
            "id",
            "evento_id",
            "titulo",
            "descripcion",
            "fecha_inicio",
            "fecha_fin",
            "imagen_url",
            "ubicacion",
            "categorias",
            "status",
            "created_at",
            "token_qr",
            "es_privado",
            "token_qr_usado",
        ]
