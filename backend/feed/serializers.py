from rest_framework import serializers

from events.models import Evento

from .models import SwipeEvent


class SwipeEventSerializer(serializers.ModelSerializer):
    class Meta:
        model = SwipeEvent
        fields = ["id", "event", "direction", "created_at"]
        read_only_fields = ["id", "created_at"]

    def create(self, validated_data):
        validated_data["user"] = self.context["request"].user
        return super().create(validated_data)


class FeedEventSerializer(serializers.ModelSerializer):
    # Podríamos extender el EventoSerializer original o crear uno simplificado
    # Para el feed, solemos necesitar lo básico para la "card"
    distancia = serializers.FloatField(read_only=True, required=False)
    puntuacion = serializers.IntegerField(read_only=True, required=False)

    class Meta:
        model = Evento
        fields = [
            "id",
            "titulo",
            "subtitulo",
            "descripcion",
            "imagen_url",
            "fecha_inicio",
            "fecha_fin",
            "distancia",
            "puntuacion",
        ]
