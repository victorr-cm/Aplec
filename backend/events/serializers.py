from rest_framework import serializers

from .models import Categoria, Evento, EventoDataset, EventoUsuario, SolicitudAcceso, Ubicacion


class CategoriaSerializer(serializers.ModelSerializer):
    class Meta:
        model = Categoria
        fields = ["id", "nombre"]


class UbicacionSerializer(serializers.ModelSerializer):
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
        ]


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


class EventoDetailSerializer(serializers.ModelSerializer):
    """
    Serializer completo para el detalle de un evento.
    Incluye todos los campos del modelo más relaciones anidadas (ubicacion,
    categorias, dataset).
    """

    tipo = serializers.CharField(source="modalidad", read_only=True)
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


class EventoMapaSerializer(serializers.ModelSerializer):
    lat = serializers.DecimalField(source="ubicacion.latitud", max_digits=9, decimal_places=6)
    lon = serializers.DecimalField(source="ubicacion.longitud", max_digits=9, decimal_places=6)

    class Meta:
        model = Evento
        fields = ["id", "titulo", "lat", "lon", "imagen_url"]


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
