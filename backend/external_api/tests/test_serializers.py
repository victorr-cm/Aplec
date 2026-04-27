from datetime import date
from decimal import Decimal

from django.test import TestCase

from events.models import Categoria, Evento, Ubicacion
from external_api.serializers import EventoExternalSerializer


class EventoExternalSerializerTest(TestCase):
    def setUp(self):
        self.ubicacion = Ubicacion.objects.create(
            latitud="41.390205",
            longitud="2.154007",
            ciudad="Barcelona",
            comarca="Barcelones",
            direccion="Carrer de Provença, 1",
            venue="Palau de la Música",
        )
        self.categoria = Categoria.objects.create(nombre="Música")
        self.evento = Evento.objects.create(
            titulo="Jazz al Palau",
            descripcion="Concert de jazz",
            fecha_inicio=date(2026, 6, 1),
            fecha_fin=date(2026, 6, 1),
            precio_entrada=Decimal("15.00"),
            es_gratuito=False,
            modalidad="presencial",
            imagen_url="https://example.com/img.jpg",
            url_web="https://example.com",
            ubicacion=self.ubicacion,
        )
        self.evento.categorias.add(self.categoria)
        # Simulate annotated distance_km
        self.evento.distance_km = 2.3

    def test_expected_fields_present(self):
        data = EventoExternalSerializer(self.evento).data
        expected = {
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
        }
        self.assertEqual(set(data.keys()), expected)

    def test_categorias_returns_name_list(self):
        data = EventoExternalSerializer(self.evento).data
        self.assertEqual(data["categorias"], ["Música"])

    def test_ubicacion_fields(self):
        data = EventoExternalSerializer(self.evento).data
        ubicacion = data["ubicacion"]
        self.assertEqual(
            set(ubicacion.keys()),
            {"latitud", "longitud", "ciudad", "comarca", "direccion", "venue"},
        )
        self.assertEqual(ubicacion["ciudad"], "Barcelona")

    def test_distancia_km_from_annotation(self):
        data = EventoExternalSerializer(self.evento).data
        self.assertAlmostEqual(float(data["distancia_km"]), 2.3, places=1)
