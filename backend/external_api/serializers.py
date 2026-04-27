from rest_framework import serializers

from events.models import Evento, Ubicacion


class UbicacionExternalSerializer(serializers.ModelSerializer):
    class Meta:
        model = Ubicacion
        fields = ["latitud", "longitud", "ciudad", "comarca", "direccion", "venue"]


class EventoExternalSerializer(serializers.ModelSerializer):
    categorias = serializers.SerializerMethodField()
    ubicacion = UbicacionExternalSerializer(read_only=True)
    distancia_km = serializers.SerializerMethodField()

    class Meta:
        model = Evento
        fields = [
            "id",
            "titulo",
            "descripcion",
            "fecha_inicio",
            "fecha_fin",
            "precio_entrada",
            "es_gratuito",
            "modalidad",
            "imagen_url",
            "url_web",
            "categorias",
            "ubicacion",
            "distancia_km",
        ]

    def get_categorias(self, obj):
        return list(obj.categorias.values_list("nombre", flat=True))

    def get_distancia_km(self, obj):
        distance = getattr(obj, "distance_km", None)
        if distance is None:
            return None
        return round(float(distance), 2)
