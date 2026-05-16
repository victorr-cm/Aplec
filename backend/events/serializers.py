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


class EventoPrivadoCreateSerializer(serializers.Serializer):
    id = serializers.IntegerField(read_only=True)
    titulo = serializers.CharField(max_length=500, required=True, allow_blank=False)
    descripcion = serializers.CharField(required=False, allow_blank=True, default="")
    fecha_inicio = serializers.DateField(required=True)
    fecha_fin = serializers.DateField(required=False, allow_null=True)
    ubicacion_lat = serializers.DecimalField(max_digits=9, decimal_places=6, required=False)
    ubicacion_lon = serializers.DecimalField(max_digits=9, decimal_places=6, required=False)
    max_participantes = serializers.IntegerField(required=False, default=1)
    categorias = serializers.PrimaryKeyRelatedField(
        many=True, required=False, queryset=Categoria.objects.all()
    )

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

        # Para el POST (crear), lat y lon son obligatorios
        if self.instance is None:
            if "ubicacion_lat" not in data or "ubicacion_lon" not in data:
                raise serializers.ValidationError("ubicacion_lat y ubicacion_lon obligatorios.")

        return data

    def create(self, validated_data):
        user = self.context["request"].user

        ubicacion_lat = validated_data.pop("ubicacion_lat")
        ubicacion_lon = validated_data.pop("ubicacion_lon")
        max_participantes = validated_data.pop("max_participantes", 1)
        categorias = validated_data.pop("categorias", [])

        from .utils.comarcas import actualizar_comarca_desde_coordenadas

        ubicacion = Ubicacion.objects.create(latitud=ubicacion_lat, longitud=ubicacion_lon)
        actualizar_comarca_desde_coordenadas(ubicacion)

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

        if "categorias" in validated_data:
            instance.categorias.set(validated_data["categorias"])

        instance.save()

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


class MisEventosSerializer(serializers.ModelSerializer):
    """Serializer para MisEventosListView — incluye detalle del evento anidado"""

    titulo = serializers.CharField(source="evento.titulo")
    descripcion = serializers.CharField(source="evento.descripcion")
    fecha_inicio = serializers.DateField(source="evento.fecha_inicio")
    fecha_fin = serializers.DateField(source="evento.fecha_fin")
    imagen_url = serializers.URLField(source="evento.imagen_url")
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
    imagen_url = serializers.URLField(source="evento.imagen_url")
    ubicacion = UbicacionSerializer(source="evento.ubicacion", read_only=True)
    categorias = CategoriaSerializer(source="evento.categorias", many=True, read_only=True)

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
        ]
