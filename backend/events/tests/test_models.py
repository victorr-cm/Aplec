from django.contrib.auth import get_user_model
from django.db import IntegrityError
from django.test import TestCase

from events.models import (
    Asistencia,
    Categoria,
    Evento,
    EventoDataset,
    EventoUsuario,
    SolicitudAcceso,
    Ubicacion,
)

User = get_user_model()


class CategoriaModelTest(TestCase):

    def test_str_returns_nombre(self):
        cat = Categoria.objects.create(nombre="Música")
        self.assertEqual(str(cat), "Música")

    def test_activa_default_true(self):
        cat = Categoria.objects.create(nombre="Teatro")
        self.assertTrue(cat.activa)

    def test_nombre_unique(self):
        Categoria.objects.create(nombre="Dansa")
        with self.assertRaises(IntegrityError):
            Categoria.objects.create(nombre="Dansa")


class UbicacionModelTest(TestCase):

    def test_str_with_venue(self):
        ubi = Ubicacion.objects.create(
            latitud="41.39",
            longitud="2.15",
            ciudad="Barcelona",
            venue="Palau",
        )
        self.assertEqual(str(ubi), "Palau - Barcelona")

    def test_str_without_venue(self):
        ubi = Ubicacion.objects.create(
            latitud="41.39",
            longitud="2.15",
            ciudad="Barcelona",
        )
        self.assertEqual(str(ubi), "Barcelona")

    def test_optional_fields_default_null(self):
        ubi = Ubicacion.objects.create(
            latitud="41.39",
            longitud="2.15",
            ciudad="BCN",
        )
        self.assertEqual(ubi.direccion, "")
        self.assertEqual(ubi.codigo_postal, "")
        self.assertEqual(ubi.comarca, "")
        self.assertEqual(ubi.municipio, "")
        self.assertEqual(ubi.region, "")
        self.assertEqual(ubi.venue, "")


class EventoModelTest(TestCase):

    def test_str_returns_titulo(self):
        evento = Evento.objects.create(titulo="Festa Major")
        self.assertEqual(str(evento), "Festa Major")

    def test_boolean_defaults(self):
        evento = Evento.objects.create(titulo="Test")
        self.assertFalse(evento.es_gratuito)
        self.assertFalse(evento.es_permanente)
        self.assertFalse(evento.ocultar_fechas)
        self.assertFalse(evento.fecha_fin_aproximada)
        self.assertFalse(evento.es_destacada)
        self.assertTrue(evento.activo)

    def test_timestamps_auto_set(self):
        evento = Evento.objects.create(titulo="Test")
        self.assertIsNotNone(evento.created_at)
        self.assertIsNotNone(evento.updated_at)

    def test_ubicacion_set_null_on_delete(self):
        ubi = Ubicacion.objects.create(
            latitud="41.39",
            longitud="2.15",
            ciudad="BCN",
        )
        evento = Evento.objects.create(titulo="Test", ubicacion=ubi)
        ubi.delete()
        evento.refresh_from_db()
        self.assertIsNone(evento.ubicacion)


class EventoDatasetModelTest(TestCase):

    def test_str_returns_external_id(self):
        evento = Evento.objects.create(titulo="Test")
        ds = EventoDataset.objects.create(evento=evento, external_id="abc-123")
        self.assertEqual(str(ds), "abc-123")

    def test_external_id_unique(self):
        e1 = Evento.objects.create(titulo="Test1")
        e2 = Evento.objects.create(titulo="Test2")
        EventoDataset.objects.create(evento=e1, external_id="dup-id")
        with self.assertRaises(IntegrityError):
            EventoDataset.objects.create(evento=e2, external_id="dup-id")

    def test_one_to_one_with_evento(self):
        evento = Evento.objects.create(titulo="Test")
        EventoDataset.objects.create(evento=evento, external_id="first")
        with self.assertRaises(IntegrityError):
            EventoDataset.objects.create(evento=evento, external_id="second")


class EventoUsuarioModelTest(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            email="test@example.com",
            password="pass1234",
        )
        self.evento = Evento.objects.create(titulo="Mi evento")

    def test_str_representation(self):
        eu = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.user,
        )
        self.assertEqual(str(eu), f"{self.evento} - {self.user}")

    def test_max_participantes_default(self):
        eu = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.user,
        )
        self.assertEqual(eu.max_participantes, 1)


class SolicitudAccesoModelTest(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(
            email="owner@example.com",
            password="pass1234",
        )
        self.solicitante = User.objects.create_user(
            email="guest@example.com",
            password="pass1234",
        )
        self.evento = Evento.objects.create(titulo="Test")
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.user,
        )

    def test_str_representation(self):
        sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
        )
        expected = f"{self.solicitante} -> {self.evento.titulo} (pendiente)"
        self.assertEqual(str(sol), expected)

    def test_estado_default_pendiente(self):
        sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
        )
        self.assertEqual(sol.estado, "pendiente")

    def test_unique_together_constraint(self):
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
        )
        with self.assertRaises(IntegrityError):
            SolicitudAcceso.objects.create(
                evento_usuario=self.ev_usuario,
                solicitante=self.solicitante,
            )

    def test_responded_at_null_by_default(self):
        sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
        )
        self.assertIsNone(sol.responded_at)


class AsistenciaModelTest(TestCase):

    def setUp(self):
        self.user = User.objects.create_user(email="asistente@example.com", password="pass")
        self.evento = Evento.objects.create(titulo="Test Asistencia")

    def test_asistencia_defaults(self):
        asistencia = Asistencia.objects.create(user=self.user, evento=self.evento)
        self.assertEqual(asistencia.status, "registrada")
        self.assertEqual(asistencia.validation_method, "")
        self.assertIsNone(asistencia.validated_at)
        self.assertIsNone(asistencia.qr_token)
        self.assertIsNone(asistencia.qr_token_expires_at)

    def test_asistencia_unique_together(self):
        Asistencia.objects.create(user=self.user, evento=self.evento)
        with self.assertRaises(IntegrityError):
            Asistencia.objects.create(user=self.user, evento=self.evento)


class EventoImagenFieldTest(TestCase):
    def test_evento_has_imagen_field(self):
        """Evento debe tener ImageField opcional."""
        field = Evento._meta.get_field("imagen")
        self.assertTrue(field.null)
        self.assertTrue(field.blank)
        self.assertEqual(field.upload_to, "eventos/privados/")


class SolicitudAccesoTokenQrTests(TestCase):
    """Tests for token_qr and token_qr_usado fields on SolicitudAcceso (CAP-1)."""

    def setUp(self):
        import uuid as _uuid
        self._uuid = _uuid
        self.user = User.objects.create_user(
            email="owner_qr@example.com",
            password="pass1234",
        )
        self.solicitante = User.objects.create_user(
            email="guest_qr@example.com",
            password="pass1234",
        )
        self.solicitante2 = User.objects.create_user(
            email="guest_qr2@example.com",
            password="pass1234",
        )
        self.evento = Evento.objects.create(titulo="Evento QR Test")
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.user,
            visibilidad="privado",
        )

    def test_token_qr_defaults_to_none(self):
        sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
        )
        self.assertIsNone(sol.token_qr)

    def test_token_qr_usado_defaults_to_false(self):
        sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
        )
        self.assertFalse(sol.token_qr_usado)

    def test_token_qr_can_be_set_and_retrieved(self):
        token = self._uuid.uuid4()
        sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
            token_qr=token,
        )
        sol.refresh_from_db()
        self.assertEqual(sol.token_qr, token)

    def test_token_qr_is_unique(self):
        from django.db import IntegrityError as _IntegrityError
        token = self._uuid.uuid4()
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
            token_qr=token,
        )
        with self.assertRaises(_IntegrityError):
            SolicitudAcceso.objects.create(
                evento_usuario=self.ev_usuario,
                solicitante=self.solicitante2,
                token_qr=token,
            )
