from datetime import date

from django.contrib.auth import get_user_model
from django.test import TestCase

from rest_framework.test import APIRequestFactory

from events.models import (
    Asistencia,
    Categoria,
    Evento,
    EventoDataset,
    EventoUsuario,
    SolicitudAcceso,
    Ubicacion,
)
from events.serializers import (
    AsistenciaProximoSerializer,
    CategoriaSerializer,
    EventoDetailSerializer,
    EventoListSerializer,
    EventoPrivadoCreateSerializer,
    EventoUsuarioSerializer,
    SolicitudAccesoSerializer,
    UbicacionSerializer,
)

User = get_user_model()
factory = APIRequestFactory()


class CategoriaSerializerTest(TestCase):

    def test_serializes_fields(self):
        cat = Categoria.objects.create(nombre="Música")
        data = CategoriaSerializer(cat).data
        self.assertEqual(set(data.keys()), {"id", "nombre"})
        self.assertEqual(data["nombre"], "Música")


class UbicacionSerializerTest(TestCase):

    def test_serializes_fields(self):
        ubi = Ubicacion.objects.create(
            latitud="41.390000",
            longitud="2.150000",
            ciudad="Barcelona",
            comarca="Barcelones",
            direccion="Rambla 1",
            codigo_postal="08001",
        )
        data = UbicacionSerializer(ubi).data
        expected_keys = {
            "id",
            "direccion",
            "ciudad",
            "comarca",
            "codigo_postal",
            "latitud",
            "longitud",
            "comarca_detectada",
            "es_comarca_valida",
        }
        self.assertEqual(set(data.keys()), expected_keys)
        self.assertEqual(data["ciudad"], "Barcelona")


class EventoListSerializerTest(TestCase):

    def setUp(self):
        self.cat = Categoria.objects.create(nombre="Test")
        self.ubi = Ubicacion.objects.create(
            latitud="41.39",
            longitud="2.15",
            ciudad="BCN",
        )
        self.evento = Evento.objects.create(
            titulo="Festa",
            modalidad="popular",
            ubicacion=self.ubi,
            precio_entrada="5.00",
            es_gratuito=False,
            fecha_inicio=date(2026, 6, 1),
            fecha_fin=date(2026, 6, 2),
            imagen_url="https://example.com/img.jpg",
        )
        self.evento.categorias.add(self.cat)

    def test_contains_expected_fields(self):
        data = EventoListSerializer(self.evento).data
        expected_keys = {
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
        }
        self.assertEqual(set(data.keys()), expected_keys)

    def test_tipo_alias_modalidad(self):
        data = EventoListSerializer(self.evento).data
        self.assertEqual(data["tipo"], "popular")

    def test_precio_alias_precio_entrada(self):
        data = EventoListSerializer(self.evento).data
        self.assertEqual(str(data["precio"]), "5.00")

    def test_ubicacion_nested(self):
        data = EventoListSerializer(self.evento).data
        self.assertEqual(data["ubicacion"]["ciudad"], "BCN")

    def test_categorias_nested(self):
        data = EventoListSerializer(self.evento).data
        self.assertEqual(len(data["categorias"]), 1)
        self.assertEqual(data["categorias"][0]["nombre"], "Test")


class EventoDetailSerializerTest(TestCase):

    def setUp(self):
        self.evento = Evento.objects.create(
            titulo="Detalle",
            modalidad="teatro",
            precio_entrada="12.00",
        )
        EventoDataset.objects.create(
            evento=self.evento,
            external_id="ext-1",
            url_original="https://example.com",
            raw_data={"key": "val"},
        )

    def test_includes_dataset(self):
        data = EventoDetailSerializer(self.evento).data
        self.assertIsNotNone(data["dataset"])
        self.assertEqual(data["dataset"]["external_id"], "ext-1")

    def test_includes_timestamps(self):
        data = EventoDetailSerializer(self.evento).data
        self.assertIn("created_at", data)
        self.assertIn("updated_at", data)

    def test_dataset_null_when_missing(self):
        evento = Evento.objects.create(titulo="Sin dataset")
        data = EventoDetailSerializer(evento).data
        self.assertIsNone(data["dataset"])


class EventoUsuarioSerializerTest(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            email="owner@example.com",
            password="pass1234",
        )
        self.evento = Evento.objects.create(titulo="Evento test")

    def test_creador_is_read_only(self):
        self.assertIn(
            "creador",
            EventoUsuarioSerializer.Meta.read_only_fields,
        )

    def test_estado_moderacion_is_read_only(self):
        self.assertIn(
            "estado_moderacion",
            EventoUsuarioSerializer.Meta.read_only_fields,
        )

    def test_validate_evento_duplicado(self):
        EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.user,
        )
        serializer = EventoUsuarioSerializer(
            data={"evento": self.evento.id, "max_participantes": 5},
        )
        self.assertFalse(serializer.is_valid())
        self.assertIn("evento", serializer.errors)


class SolicitudAccesoSerializerTest(TestCase):

    def setUp(self):
        self.owner = User.objects.create_user(
            email="owner@example.com",
            password="pass1234",
        )
        self.guest = User.objects.create_user(
            email="guest@example.com",
            password="pass1234",
        )
        self.evento = Evento.objects.create(titulo="Evento privado")
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.owner,
            max_participantes=2,
            visibilidad="privado",  # <--- CLAVE PARA NO FALLAR
        )

    def _make_request(self, user):
        request = factory.post("/fake/")
        request.user = user
        return request

    def test_solicitante_y_evento_son_read_only(self):
        # Ahora también el evento_usuario es de solo lectura (pues viene por la URL/contexto)
        self.assertIn("solicitante", SolicitudAccesoSerializer.Meta.read_only_fields)
        self.assertIn("evento_usuario", SolicitudAccesoSerializer.Meta.read_only_fields)

    def test_valid_solicitud(self):
        serializer = SolicitudAccesoSerializer(
            data={},  # El data va vacío, el evento viene del context
            context={"request": self._make_request(self.guest), "evento_usuario": self.ev_usuario},
        )
        self.assertTrue(serializer.is_valid())

    def test_owner_cannot_request_own_event(self):
        serializer = SolicitudAccesoSerializer(
            data={},
            context={"request": self._make_request(self.owner), "evento_usuario": self.ev_usuario},
        )
        self.assertFalse(serializer.is_valid())

    def test_duplicate_request_rejected(self):
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.guest,
        )
        serializer = SolicitudAccesoSerializer(
            data={},
            context={"request": self._make_request(self.guest), "evento_usuario": self.ev_usuario},
        )
        self.assertFalse(serializer.is_valid())

    def test_full_event_rejected(self):
        self.ev_usuario.max_participantes = 1
        self.ev_usuario.save()
        # Llenamos el evento
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.guest,
            estado="aceptada",
        )
        third = User.objects.create_user(
            email="third@example.com",
            password="pass1234",
        )
        serializer = SolicitudAccesoSerializer(
            data={},
            context={"request": self._make_request(third), "evento_usuario": self.ev_usuario},
        )
        self.assertFalse(serializer.is_valid())

    def test_evento_no_privado_rejected(self):
        # Necesitamos un nuevo Evento porque EventoUsuario es OneToOne
        otro_evento = Evento.objects.create(titulo="Evento Publico")
        # Creamos un evento público
        ev_publico = EventoUsuario.objects.create(
            evento=otro_evento, creador=self.owner, visibilidad="publico"
        )
        serializer = SolicitudAccesoSerializer(
            data={},
            context={"request": self._make_request(self.guest), "evento_usuario": ev_publico},
        )
        self.assertFalse(serializer.is_valid())
        self.assertIn("non_field_errors", serializer.errors)


class EventoPrivadoCreateSerializerTest(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            email="owner@example.com",
            password="pass1234",
        )
        self.request = factory.post("/fake/")
        self.request.user = self.user

    def test_titulo_is_required(self):
        data = {
            "fecha_inicio": str(date.today()),
            "direccion": "Carrer Nou, 1",
            "municipio": "Barcelona",
            "codigo_postal": "08001",
            "provincia": "Barcelona",
        }
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("titulo", serializer.errors)

    def test_fecha_inicio_futura(self):
        data = {
            "titulo": "Mi Evento",
            "fecha_inicio": "2000-01-01",
            "direccion": "Carrer Nou, 1",
            "municipio": "Barcelona",
            "codigo_postal": "08001",
            "provincia": "Barcelona",
        }
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("fecha_inicio", serializer.errors)

    def test_fecha_fin_mayor_inicio(self):
        data = {
            "titulo": "Mi Evento",
            "fecha_inicio": "2030-01-05",
            "fecha_fin": "2030-01-01",
            "direccion": "Carrer Nou, 1",
            "municipio": "Barcelona",
            "codigo_postal": "08001",
            "provincia": "Barcelona",
        }
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("fecha_fin", serializer.errors)

    def test_max_participantes_mayor_cero(self):
        data = {
            "titulo": "Mi Evento",
            "fecha_inicio": "2030-01-01",
            "direccion": "Carrer Nou, 1",
            "municipio": "Barcelona",
            "codigo_postal": "08001",
            "provincia": "Barcelona",
            "max_participantes": 0,
        }
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("max_participantes", serializer.errors)

    def test_ubicacion_required_on_create(self):
        data = {
            "titulo": "Mi Evento",
            "fecha_inicio": "2030-01-01",
        }
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("direccion", serializer.errors)

    def _valid_base_data(self):
        """Payload mínimo válido con los nuevos campos de dirección."""
        return {
            "titulo": "Concert de Jazz",
            "fecha_inicio": "2030-06-01",
            "direccion": "Carrer de la Diputació, 185",
            "municipio": "Barcelona",
            "codigo_postal": "08011",
            "provincia": "Barcelona",
        }

    def test_titulo_con_emoji_rechazado(self):
        data = self._valid_base_data()
        data["titulo"] = "Concert 🎵"
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("titulo", serializer.errors)

    def test_titulo_solo_emojis_rechazado(self):
        data = self._valid_base_data()
        data["titulo"] = "🎵🎶🎸"
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("titulo", serializer.errors)

    def test_titulo_sin_emojis_aceptado(self):
        data = self._valid_base_data()
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertTrue(serializer.is_valid(), serializer.errors)

    def test_direccion_requerida(self):
        data = self._valid_base_data()
        del data["direccion"]
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("direccion", serializer.errors)

    def test_municipio_requerido(self):
        data = self._valid_base_data()
        del data["municipio"]
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("municipio", serializer.errors)

    def test_codigo_postal_requerido(self):
        data = self._valid_base_data()
        del data["codigo_postal"]
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("codigo_postal", serializer.errors)

    def test_provincia_requerida(self):
        data = self._valid_base_data()
        del data["provincia"]
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertFalse(serializer.is_valid())
        self.assertIn("provincia", serializer.errors)

    def test_create_guarda_ubicacion_y_evento(self):
        data = self._valid_base_data()
        serializer = EventoPrivadoCreateSerializer(data=data, context={"request": self.request})
        self.assertTrue(serializer.is_valid(), serializer.errors)
        evento = serializer.save()
        self.assertEqual(evento.ubicacion.direccion, "Carrer de la Diputació, 185")
        self.assertEqual(evento.ubicacion.municipio, "Barcelona")
        self.assertEqual(evento.ubicacion.codigo_postal, "08011")
        self.assertEqual(evento.ubicacion.region, "Barcelona")
        self.assertEqual(evento.titulo, "Concert de Jazz")


# ─────── AsistenciaProximoSerializer — imagen_url + token_qr_usado (T03) ───────


class AsistenciaProximoSerializerTest(TestCase):
    """
    Tests for AsistenciaProximoSerializer.imagen_url resolution and token_qr_usado field.
    T03: RED tests written before the serializer fix (T04).
    Covers REQ-A2-1, REQ-A2-2, REQ-A3-1, REQ-A3-2, REQ-A3-3.
    """

    def setUp(self):
        self.owner = User.objects.create_user(
            email="owner_ser@example.com", password="pass1234"
        )
        self.attendee = User.objects.create_user(
            email="attendee_ser@example.com", password="pass1234"
        )
        # Private event (no external imagen_url; imagen FileField left empty)
        self.evento_privado = Evento.objects.create(
            titulo="Evento Privado Ser",
            imagen_url="https://example.com/fallback.jpg",
        )
        self.ev_usuario_priv = EventoUsuario.objects.create(
            evento=self.evento_privado,
            creador=self.owner,
            visibilidad="privado",
        )
        # Public event
        self.evento_publico = Evento.objects.create(
            titulo="Evento Publico Ser",
            imagen_url="https://example.com/public.jpg",
        )

        # Build a fake request (needed for build_absolute_uri)
        self.request = factory.get("/api/eventos/proximos/")

    def _make_asistencia_with_solicitud(self, token_qr_usado=False):
        """Create Asistencia + SolicitudAcceso with the Prefetch attr expected by the serializer."""
        sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario_priv,
            solicitante=self.attendee,
            estado="aceptada",
            token_qr_usado=token_qr_usado,
        )
        asistencia = Asistencia.objects.create(
            user=self.attendee,
            evento=self.evento_privado,
            status="registrada",
        )
        # Simulate the Prefetch annotation set by ProximosEventosView
        self.ev_usuario_priv.solicitudes_aceptadas_usuario = [sol]
        return asistencia

    def _serialize(self, asistencia):
        return AsistenciaProximoSerializer(asistencia, context={"request": self.request}).data

    # ── REQ-A2-2 / Scenario A2-S2: Public event without FileField ──

    def test_public_event_imagen_url_uses_external_url(self):
        """Public event with imagen_url set — serializer returns it unchanged."""
        asistencia = Asistencia.objects.create(
            user=self.attendee,
            evento=self.evento_publico,
            status="registrada",
        )
        # Public event has no evento_usuario, so no Prefetch attr
        data = self._serialize(asistencia)
        self.assertEqual(data["imagen_url"], "https://example.com/public.jpg")

    # ── REQ-A2-2: Private event without uploaded imagen FileField — fallback ──

    def test_private_event_no_imagen_file_falls_back_to_imagen_url(self):
        """Private event without uploaded imagen falls back to evento.imagen_url."""
        asistencia = self._make_asistencia_with_solicitud(token_qr_usado=False)
        # self.evento_privado.imagen is empty (no file uploaded)
        data = self._serialize(asistencia)
        self.assertEqual(data["imagen_url"], "https://example.com/fallback.jpg")

    # ── REQ-A3-2 / Scenario A3-S2: QR not yet scanned ──

    def test_qr_not_used_token_qr_usado_is_false(self):
        """Private event with token_qr_usado=False — field is false in output."""
        asistencia = self._make_asistencia_with_solicitud(token_qr_usado=False)
        data = self._serialize(asistencia)
        self.assertFalse(data["token_qr_usado"])

    # ── REQ-A3-1 / Scenario A3-S1: QR already scanned ──

    def test_qr_used_token_qr_usado_is_true(self):
        """Private event with token_qr_usado=True — field is true in output."""
        asistencia = self._make_asistencia_with_solicitud(token_qr_usado=True)
        data = self._serialize(asistencia)
        self.assertTrue(data["token_qr_usado"])

    # ── REQ-A3-3 / Scenario A3-S3: Public event ──

    def test_public_event_token_qr_usado_is_false(self):
        """Public event (no evento_usuario) — token_qr_usado defaults to false."""
        asistencia = Asistencia.objects.create(
            user=self.attendee,
            evento=self.evento_publico,
            status="registrada",
        )
        data = self._serialize(asistencia)
        self.assertFalse(data["token_qr_usado"])
