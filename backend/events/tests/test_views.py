import uuid
from datetime import date, timedelta
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.urls import reverse
from django.utils import timezone

from rest_framework import status
from rest_framework.test import APITestCase

from events.models import (
    Asistencia,
    Categoria,
    Evento,
    EventoDataset,
    EventoGuardado,
    EventoUsuario,
    SolicitudAcceso,
    Ubicacion,
)


class _EventsSetupMixin:
    """Datos compartidos para tests de la app events."""

    def setUp(self):
        self.categoria_trad = Categoria.objects.create(
            nombre="Tradicional",
            activa=True,
        )
        self.categoria_musica = Categoria.objects.create(
            nombre="Musica",
            activa=True,
        )
        self.categoria_inactiva = Categoria.objects.create(
            nombre="Oculta",
            activa=False,
        )

        self.ubicacion_bcn = Ubicacion.objects.create(
            latitud="41.390205",
            longitud="2.154007",
            ciudad="Barcelona",
            comarca="Barcelones",
            direccion="Plaza Catalunya",
            codigo_postal="08002",
        )
        self.ubicacion_gir = Ubicacion.objects.create(
            latitud="41.979401",
            longitud="2.821426",
            ciudad="Girona",
            comarca="Girones",
            direccion="Rambla 1",
            codigo_postal="17001",
        )

        self.evento_a = Evento.objects.create(
            titulo="Festa Major",
            descripcion="Cultura y tradicion",
            modalidad="popular",
            ubicacion=self.ubicacion_bcn,
            precio_entrada="0.00",
            es_gratuito=True,
            fecha_inicio=date(2026, 5, 10),
            fecha_fin=date(2026, 5, 12),
            imagen_url="https://example.com/festa.jpg",
            activo=True,
        )
        self.evento_a.categorias.add(self.categoria_trad)

        self.evento_b = Evento.objects.create(
            titulo="Concert Jazz",
            descripcion="Noche de jazz en directo",
            modalidad="musica",
            ubicacion=self.ubicacion_gir,
            precio_entrada="25.00",
            es_gratuito=False,
            fecha_inicio=date(2026, 5, 20),
            fecha_fin=date(2026, 5, 20),
            imagen_url="https://example.com/jazz.jpg",
            activo=True,
        )
        self.evento_b.categorias.add(self.categoria_musica)

        self.evento_c = Evento.objects.create(
            titulo="Fira Gastronomica",
            descripcion="Comida local y mercado",
            modalidad="gastronomia",
            ubicacion=self.ubicacion_bcn,
            precio_entrada="10.00",
            es_gratuito=False,
            fecha_inicio=date(2026, 6, 1),
            fecha_fin=date(2026, 6, 2),
            imagen_url="https://example.com/fira.jpg",
            activo=True,
        )
        self.evento_c.categorias.add(self.categoria_trad, self.categoria_musica)

        self.evento_inactivo = Evento.objects.create(
            titulo="Evento Inactivo",
            descripcion="No debe aparecer",
            modalidad="privado",
            ubicacion=self.ubicacion_bcn,
            precio_entrada="99.99",
            es_gratuito=False,
            fecha_inicio=date(2026, 7, 1),
            activo=False,
        )
        self.evento_inactivo.categorias.add(self.categoria_trad)

        EventoDataset.objects.create(
            evento=self.evento_b,
            external_id="ext-123",
            url_original="https://dataset.example/evento/123",
            raw_data={"fuente": "dataset-x"},
        )

        user_model = get_user_model()
        self.user = user_model.objects.create_user(
            email="testuser@example.com",
            password="password123",
        )
        self.other_user = user_model.objects.create_user(
            email="otheruser@example.com",
            password="password123",
        )
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento_a,
            creador=self.user,
        )

    def _ids_from_results(self, response):
        return [item["id"] for item in response.data["results"]]


# ───────────────────── Categorías ─────────────────────


class CategoriaListViewTest(_EventsSetupMixin, APITestCase):

    def test_get_categorias_sin_auth(self):
        response = self.client.get("/api/categorias/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        nombres = [item["nombre"] for item in response.data]
        self.assertIn("Tradicional", nombres)
        self.assertIn("Musica", nombres)
        self.assertNotIn("Oculta", nombres)


# ───────────────────── Listado eventos ─────────────────────


class EventoListViewTest(_EventsSetupMixin, APITestCase):

    def test_listado_basico_paginado(self):
        response = self.client.get("/api/eventos/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("count", response.data)
        self.assertIn("results", response.data)
        ids = self._ids_from_results(response)
        self.assertIn(self.evento_a.id, ids)
        self.assertIn(self.evento_b.id, ids)
        self.assertIn(self.evento_c.id, ids)
        self.assertNotIn(self.evento_inactivo.id, ids)

    def test_search_titulo_descripcion(self):
        response = self.client.get("/api/eventos/?search=jazz")
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_filtro_categoria_multiple(self):
        url = (
            f"/api/eventos/"
            f"?categoria={self.categoria_trad.id}"
            f"&categoria={self.categoria_musica.id}"
        )
        response = self.client.get(url)
        ids = self._ids_from_results(response)
        self.assertEqual(
            set(ids),
            {self.evento_a.id, self.evento_b.id, self.evento_c.id},
        )

    def test_filtro_ciudad(self):
        response = self.client.get("/api/eventos/?ciudad=barc")
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})

    def test_filtro_comarca(self):
        response = self.client.get("/api/eventos/?comarca=giron")
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_filtro_rango_fechas(self):
        response = self.client.get(
            "/api/eventos/?fecha_desde=2026-05-15&fecha_hasta=2026-05-31",
        )
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_filtro_precio_max(self):
        response = self.client.get("/api/eventos/?precio_max=10")
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})

    def test_filtro_es_gratuito(self):
        response = self.client.get("/api/eventos/?es_gratuito=true")
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_a.id])

    def test_filtros_combinados(self):
        url = (
            f"/api/eventos/?categoria={self.categoria_musica.id}&"
            "ciudad=barcelona&precio_max=15&es_gratuito=false"
        )
        response = self.client.get(url)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_c.id])

    def test_ordering_fecha_inicio(self):
        response = self.client.get("/api/eventos/?ordering=fecha_inicio")
        ids = self._ids_from_results(response)
        self.assertEqual(
            ids,
            [self.evento_a.id, self.evento_b.id, self.evento_c.id],
        )

    def test_ordering_precio(self):
        response = self.client.get("/api/eventos/?ordering=precio_entrada")
        ids = self._ids_from_results(response)
        self.assertEqual(
            ids,
            [self.evento_a.id, self.evento_c.id, self.evento_b.id],
        )


class EventoMapaViewTest(_EventsSetupMixin, APITestCase):

    def setUp(self):
        super().setUp()
        # Limpiar caché antes de cada test
        from django.core.cache import cache

        cache.clear()

    def test_mapa_basico_sin_filtros(self):
        response = self.client.get("/api/eventos/mapa/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = [item["id"] for item in response.data]
        self.assertIn(self.evento_a.id, ids)
        self.assertIn(self.evento_b.id, ids)
        self.assertIn(self.evento_c.id, ids)
        self.assertNotIn(self.evento_inactivo.id, ids)

    def test_mapa_retorna_categorias(self):
        response = self.client.get("/api/eventos/mapa/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        found = next(item for item in response.data if item["id"] == self.evento_a.id)
        self.assertIn("categorias", found)
        self.assertEqual(found["categorias"][0]["nombre"], "Tradicional")

    def test_mapa_filtro_categoria(self):
        url = f"/api/eventos/mapa/?categoria={self.categoria_trad.id}"
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = [item["id"] for item in response.data]
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})


# ───────────────────── Detalle evento ─────────────────────


class EventoDetailViewTest(_EventsSetupMixin, APITestCase):

    def test_detail_ok(self):
        response = self.client.get(f"/api/eventos/{self.evento_b.id}/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["id"], self.evento_b.id)
        self.assertEqual(response.data["titulo"], "Concert Jazz")
        self.assertIsNotNone(response.data["ubicacion"])
        self.assertGreaterEqual(len(response.data["categorias"]), 1)
        self.assertIsNotNone(response.data["dataset"])
        self.assertEqual(response.data["dataset"]["external_id"], "ext-123")

    def test_detail_404(self):
        response = self.client.get("/api/eventos/999999/")
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)


# ───────────────────── Eventos de usuario ─────────────────────


class EventoUsuarioCreateViewTest(_EventsSetupMixin, APITestCase):

    def test_create_anonimo_falla(self):
        data = {"evento": self.evento_b.id, "max_participantes": 5}
        response = self.client.post("/api/eventos/usuario/", data)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_create_autenticado_ok(self):
        self.client.force_authenticate(user=self.user)
        data = {
            "evento": self.evento_b.id,
            "visibilidad": "publico",
            "max_participantes": 20,
        }
        response = self.client.post("/api/eventos/usuario/", data)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["creador"], self.user.id)

    def test_create_duplicado_falla(self):
        self.client.force_authenticate(user=self.other_user)
        data = {
            "evento": self.evento_a.id,
            "visibilidad": "publico",
            "max_participantes": 10,
        }
        response = self.client.post("/api/eventos/usuario/", data)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_create_max_participantes_invalido_falla(self):
        self.client.force_authenticate(user=self.user)
        data = {
            "evento": self.evento_b.id,
            "max_participantes": -5,
        }
        response = self.client.post("/api/eventos/usuario/", data)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class MisEventosListViewTest(_EventsSetupMixin, APITestCase):

    def test_solo_muestra_propios(self):
        EventoUsuario.objects.create(
            evento=self.evento_b,
            creador=self.other_user,
        )
        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/eventos/mis-eventos/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data["results"]), 1)

    def test_anonimo_falla(self):
        response = self.client.get("/api/eventos/mis-eventos/")
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


# ───────────────────── Solicitudes de acceso ─────────────────────


class SolicitudAccesoCreateViewTest(_EventsSetupMixin, APITestCase):

    def setUp(self):
        super().setUp()
        # Forzamos que este evento de usuario del mixin sea privado
        self.ev_usuario.visibilidad = "privado"
        self.ev_usuario.save()

    def test_solicitar_anonimo_falla(self):
        response = self.client.post(f"/api/eventos-privados/{self.ev_usuario.id}/solicitar/", {})
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_solicitar_acceso_ok(self):
        self.client.force_authenticate(user=self.other_user)
        response = self.client.post(f"/api/eventos-privados/{self.ev_usuario.id}/solicitar/", {})
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["solicitante"], self.other_user.id)
        self.assertEqual(response.data["estado"], "pendiente")

    def test_solicitar_duplicado_falla(self):
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
        )
        self.client.force_authenticate(user=self.other_user)
        response = self.client.post(f"/api/eventos-privados/{self.ev_usuario.id}/solicitar/", {})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_solicitar_propio_evento_falla(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.post(f"/api/eventos-privados/{self.ev_usuario.id}/solicitar/", {})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_solicitar_evento_lleno_falla(self):
        self.ev_usuario.max_participantes = 1
        self.ev_usuario.save()
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
            estado="aceptada",
        )
        third_user = get_user_model().objects.create_user(
            email="third@example.com",
            password="password123",
        )
        self.client.force_authenticate(user=third_user)
        response = self.client.post(f"/api/eventos-privados/{self.ev_usuario.id}/solicitar/", {})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class SolicitudesRecibidasListViewTest(_EventsSetupMixin, APITestCase):
    def test_anonimo_falla(self):
        response = self.client.get(
            f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/recibidas/"
        )
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_solo_mostradas_al_dueno(self):
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
            estado="pendiente",
        )
        self.client.force_authenticate(user=self.user)
        response = self.client.get(
            f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/recibidas/"
        )
        self.assertEqual(len(response.data["results"]), 1)
        # Si otro lo intenta (el solicitante por ejemplo), falla o le devuelve vacío según permisos
        self.client.force_authenticate(user=self.other_user)
        response = self.client.get(
            f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/recibidas/"
        )
        # La vista ahora tira PermissonDenied, si da error 403 está bien
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_response_shape_includes_solicitante_username(self):
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
            estado="pendiente",
        )
        self.client.force_authenticate(user=self.user)
        response = self.client.get(
            f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/recibidas/"
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        item = response.data["results"][0]
        for field in ["id", "solicitante_id", "solicitante_username", "estado", "created_at"]:
            self.assertIn(field, item)
        self.assertIsNotNone(item["solicitante_username"])

    def test_solicitante_username_falls_back_to_email(self):
        # other_user has username=None — should fall back to email
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
            estado="pendiente",
        )
        self.client.force_authenticate(user=self.user)
        response = self.client.get(
            f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/recibidas/"
        )
        item = response.data["results"][0]
        self.assertEqual(item["solicitante_username"], self.other_user.email)


class SolicitudAccesoUpdateViewTest(_EventsSetupMixin, APITestCase):

    def test_responder_ok_por_dueno(self):
        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
        )
        self.client.force_authenticate(user=self.user)
        url = f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/{solicitud.id}/responder/"
        response = self.client.patch(url, {"estado": "aceptada"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["estado"], "aceptada")
        self.assertIsNotNone(response.data["responded_at"])

    def test_responder_falla_por_no_dueno(self):
        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
        )
        hacker = get_user_model().objects.create_user(
            email="hacker@example.com",
            password="123",
        )
        self.client.force_authenticate(user=hacker)
        url = f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/{solicitud.id}/responder/"
        response = self.client.patch(url, {"estado": "aceptada"})
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_responder_solicitud_ya_resuelta_falla(self):
        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
            estado="aceptada",
        )
        self.client.force_authenticate(user=self.user)
        url = f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/{solicitud.id}/responder/"
        response = self.client.patch(url, {"estado": "rechazada"})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_responder_estado_invalido_falla(self):

        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
        )
        self.client.force_authenticate(user=self.user)
        url = f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/{solicitud.id}/responder/"
        response = self.client.patch(url, {"estado": "inventado"})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_responder_body_vacio_falla(self):
        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.other_user,
        )
        self.client.force_authenticate(user=self.user)
        url = f"/api/eventos-privados/{self.ev_usuario.id}/solicitudes/{solicitud.id}/responder/"
        response = self.client.patch(url, {})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


# ───────────────────── Eventos Privados V2 (Nuevos Endpoints) ─────────────────────


class EventoPrivadoViewTest(_EventsSetupMixin, APITestCase):

    def test_crear_evento_ok(self):
        """Tests: crear ok -> 201"""
        self.client.force_authenticate(user=self.user)
        data = {
            "titulo": "Mi Evento Privado",
            "descripcion": "Una descripción genial",
            "fecha_inicio": "2030-10-10",
            "direccion": "Carrer de la Diputació, 185",
            "municipio": "Barcelona",
            "codigo_postal": "08011",
            "provincia": "Barcelona",
            "max_participantes": 10,
        }
        response = self.client.post("/api/eventos-privados/", data, format="json")
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        # Verify it was created
        evento_id = response.data.get("id")
        evento = Evento.objects.get(id=evento_id)
        self.assertEqual(evento.tipo, "usuario")
        self.assertEqual(evento.evento_usuario.creador, self.user)
        self.assertEqual(evento.evento_usuario.visibilidad, "privado")

    def test_crear_evento_sin_titulo(self):
        """Tests: crear sin titulo -> 400"""
        self.client.force_authenticate(user=self.user)
        data = {
            "fecha_inicio": "2030-10-10",
            "direccion": "Carrer Nou, 1",
            "municipio": "Barcelona",
            "codigo_postal": "08001",
            "provincia": "Barcelona",
        }
        response = self.client.post("/api/eventos-privados/", data, format="json")
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_editar_siendo_creador_ok(self):
        """Tests: editar siendo creador -> 200 y ubicacion se preserva"""
        self.client.force_authenticate(user=self.user)
        ubi = Ubicacion.objects.create(
            direccion="Carrer Original, 1",
            municipio="Barcelona",
            codigo_postal="08001",
            region="Barcelona",
        )
        evento = Evento.objects.create(
            titulo="Original", fecha_inicio=date(2030, 1, 1), ubicacion=ubi, tipo="usuario"
        )
        EventoUsuario.objects.create(evento=evento, creador=self.user, visibilidad="privado")

        url_update = f"/api/eventos-privados/{evento.id}/"
        data_update = {
            "titulo": "Evento Editado",
            "fecha_inicio": "2030-10-10",
            "direccion": "Carrer Nou, 99",
            "municipio": "Barcelona",
            "codigo_postal": "08001",
            "provincia": "Barcelona",
        }

        response_update = self.client.put(url_update, data_update, format="json")
        self.assertEqual(response_update.status_code, status.HTTP_200_OK)
        evento.refresh_from_db()
        self.assertEqual(evento.titulo, "Evento Editado")
        ubi.refresh_from_db()
        self.assertEqual(ubi.direccion, "Carrer Nou, 99")

    def test_editar_sin_ser_creador(self):
        """Tests: editar sin ser creador -> 403"""
        ubi = Ubicacion.objects.create(latitud="41.3851", longitud="2.1734")
        evento = Evento.objects.create(
            titulo="Original", fecha_inicio=date(2030, 1, 1), ubicacion=ubi, tipo="usuario"
        )
        EventoUsuario.objects.create(evento=evento, creador=self.user, visibilidad="privado")

        self.client.force_authenticate(user=self.other_user)
        url_update = f"/api/eventos-privados/{evento.id}/"
        data_update = {"titulo": "Hack", "fecha_inicio": "2030-10-10"}
        response_update = self.client.put(url_update, data_update, format="json")
        self.assertEqual(response_update.status_code, status.HTTP_403_FORBIDDEN)

    def test_eliminar_siendo_creador_ok(self):
        """DELETE por el creador -> 204 y evento eliminado."""
        self.client.force_authenticate(user=self.user)
        ubi = Ubicacion.objects.create(
            direccion="Carrer 1",
            municipio="BCN",
            codigo_postal="08001",
            region="Barcelona",
        )
        evento = Evento.objects.create(
            titulo="A Eliminar",
            fecha_inicio=date(2030, 1, 1),
            ubicacion=ubi,
            tipo="usuario",
        )
        EventoUsuario.objects.create(evento=evento, creador=self.user, visibilidad="privado")

        response = self.client.delete(f"/api/eventos-privados/{evento.id}/eliminar/")
        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(Evento.objects.filter(id=evento.id).exists())
        self.assertFalse(Ubicacion.objects.filter(id=ubi.id).exists())

    def test_eliminar_sin_ser_creador(self):
        """DELETE por otro usuario -> 403."""
        ubi = Ubicacion.objects.create(
            direccion="Carrer 1",
            municipio="BCN",
            codigo_postal="08001",
            region="Barcelona",
        )
        evento = Evento.objects.create(
            titulo="Ajeno",
            fecha_inicio=date(2030, 1, 1),
            ubicacion=ubi,
            tipo="usuario",
        )
        EventoUsuario.objects.create(evento=evento, creador=self.user, visibilidad="privado")

        self.client.force_authenticate(user=self.other_user)
        response = self.client.delete(f"/api/eventos-privados/{evento.id}/eliminar/")
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertTrue(Evento.objects.filter(id=evento.id).exists())

    def test_eliminar_no_autenticado(self):
        """DELETE sin auth -> 401."""
        ubi = Ubicacion.objects.create(
            direccion="Carrer 1",
            municipio="BCN",
            codigo_postal="08001",
            region="Barcelona",
        )
        evento = Evento.objects.create(
            titulo="Sin Auth",
            fecha_inicio=date(2030, 1, 1),
            ubicacion=ubi,
            tipo="usuario",
        )
        EventoUsuario.objects.create(evento=evento, creador=self.user, visibilidad="privado")

        self.client.force_authenticate(user=None)
        response = self.client.delete(f"/api/eventos-privados/{evento.id}/eliminar/")
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class EventoAceptarViewTest(_EventsSetupMixin, APITestCase):
    def test_aceptar_evento_registra_swipe_y_guarda(self):
        from django.urls import reverse

        from feed.models import SwipeEvent

        self.client.force_authenticate(user=self.user)
        url = reverse("evento-aceptar", kwargs={"id": self.evento_b.id})

        response = self.client.post(url)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        # Verificar SwipeEvent
        self.assertTrue(
            SwipeEvent.objects.filter(
                user=self.user, event=self.evento_b, direction="like"
            ).exists()
        )

        # Verificar EventoGuardado
        self.assertTrue(
            EventoGuardado.objects.filter(usuario=self.user, evento=self.evento_b).exists()
        )

    def test_aceptar_evento_anonimo_falla(self):
        from django.urls import reverse

        url = reverse("evento-aceptar", kwargs={"id": self.evento_b.id})
        response = self.client.post(url)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class EventoRechazarViewTest(_EventsSetupMixin, APITestCase):
    def test_rechazar_evento_registra_swipe_dislike(self):
        from django.urls import reverse

        from feed.models import SwipeEvent

        self.client.force_authenticate(user=self.user)
        url = reverse("evento-rechazar", kwargs={"id": self.evento_b.id})

        response = self.client.post(url)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        # Verificar SwipeEvent
        self.assertTrue(
            SwipeEvent.objects.filter(
                user=self.user, event=self.evento_b, direction="dislike"
            ).exists()
        )

    def test_rechazar_evento_anonimo_falla(self):
        from django.urls import reverse

        url = reverse("evento-rechazar", kwargs={"id": self.evento_b.id})
        response = self.client.post(url)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


# ───────────────────── Validacion Híbrida Asistencia ─────────────────────


class AttendanceValidationTests(_EventsSetupMixin, APITestCase):
    def setUp(self):
        super().setUp()

        # Self.evento_a is Private (has EventoUsuario)
        # Self.evento_b is Public (has EventoDataset)

        self.attendee = get_user_model().objects.create_user(
            email="attendee_asistencia@example.com", password="pwd"
        )

        # Ensure attendee is registered for the private event (evento_a)
        self.asistencia_privada = Asistencia.objects.create(
            user=self.attendee, evento=self.evento_a, status="registrada"
        )

        # Ensure evento_b dates are valid for check-in today
        self.evento_b.fecha_inicio = timezone.now().date()
        self.evento_b.fecha_fin = timezone.now().date()
        self.evento_b.save()

    # --- TESTS PARA PaseEntradaView (POST /api/events/{pk}/attendance/qr-token/) ---
    def test_generate_qr_success(self):
        self.client.force_authenticate(user=self.attendee)
        url = reverse("qr-token", kwargs={"pk": self.evento_a.id})
        response = self.client.post(url)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("qr_token", response.data)
        self.assertIn("expires_at", response.data)

        # Check DB
        self.asistencia_privada.refresh_from_db()
        self.assertIsNotNone(self.asistencia_privada.qr_token)
        self.assertIsNotNone(self.asistencia_privada.qr_token_expires_at)

    def test_generate_qr_not_registered(self):
        self.client.force_authenticate(user=self.other_user)
        url = reverse("qr-token", kwargs={"pk": self.evento_a.id})
        response = self.client.post(url)
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_generate_qr_public_event_fails(self):
        self.client.force_authenticate(user=self.attendee)
        Asistencia.objects.create(user=self.attendee, evento=self.evento_b, status="registrada")
        url = reverse("qr-token", kwargs={"pk": self.evento_b.id})
        response = self.client.post(url)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    # --- TESTS PARA ValidarAsistenciaView (POST /api/events/{pk}/validar-asistencia/) ---
    def test_validate_qr_success(self):
        # Generate token first
        self.asistencia_privada.qr_token = uuid.uuid4()
        self.asistencia_privada.qr_token_expires_at = timezone.now() + timedelta(minutes=10)
        self.asistencia_privada.save()

        # Organizer (self.user) validates
        self.client.force_authenticate(user=self.user)
        url = reverse("validar-asistencia-qr", kwargs={"pk": self.evento_a.id})
        response = self.client.post(url, {"qr_token": str(self.asistencia_privada.qr_token)})

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("correctamente", response.data["message"])

        self.asistencia_privada.refresh_from_db()
        self.assertEqual(self.asistencia_privada.status, "completada")
        self.assertEqual(self.asistencia_privada.validation_method, "qr")

    def test_validate_qr_expired_token(self):
        self.asistencia_privada.qr_token = uuid.uuid4()
        self.asistencia_privada.qr_token_expires_at = timezone.now() - timedelta(minutes=10)
        self.asistencia_privada.save()

        self.client.force_authenticate(user=self.user)
        url = reverse("validar-asistencia-qr", kwargs={"pk": self.evento_a.id})
        response = self.client.post(url, {"qr_token": str(self.asistencia_privada.qr_token)})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_validate_qr_not_organizer(self):
        self.asistencia_privada.qr_token = uuid.uuid4()
        self.asistencia_privada.qr_token_expires_at = timezone.now() + timedelta(minutes=10)
        self.asistencia_privada.save()

        # other_user tries to validate
        self.client.force_authenticate(user=self.other_user)
        url = reverse("validar-asistencia-qr", kwargs={"pk": self.evento_a.id})
        response = self.client.post(url, {"qr_token": str(self.asistencia_privada.qr_token)})
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    # --- TESTS PARA CheckInGPSView (POST /api/events/{pk}/attendance/checkin/) ---
    def test_checkin_gps_success(self):
        self.client.force_authenticate(user=self.attendee)
        url = reverse("checkin-gps", kwargs={"pk": self.evento_b.id})

        # Send exact coordinates of evento_b (41.979401, 2.821426)
        response = self.client.post(url, {"latitude": 41.979401, "longitude": 2.821426})

        self.assertEqual(response.status_code, status.HTTP_200_OK)

        # Verify db
        asistencia = Asistencia.objects.get(user=self.attendee, evento=self.evento_b)
        self.assertEqual(asistencia.status, "completada")
        self.assertEqual(asistencia.validation_method, "geolocation")

    def test_checkin_gps_too_far(self):
        self.client.force_authenticate(user=self.attendee)
        url = reverse("checkin-gps", kwargs={"pk": self.evento_b.id})
        # Wrong coordinates
        response = self.client.post(url, {"latitude": 41.4036, "longitude": 2.1744})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn("Demasiado lejos", response.data["error"])

    def test_checkin_gps_private_event_fails(self):
        self.client.force_authenticate(user=self.attendee)
        url = reverse("checkin-gps", kwargs={"pk": self.evento_a.id})
        response = self.client.post(url, {"latitude": 41.390205, "longitude": 2.154007})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_checkin_gps_missing_coordinates(self):
        self.client.force_authenticate(user=self.attendee)
        url = reverse("checkin-gps", kwargs={"pk": self.evento_b.id})
        response = self.client.post(url)  # Missing lat/lon
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    # --- TESTS PARA AsistenciaListCreateView y AsistenciaDetailView ---
    def test_registrar_asistencia_publica(self):
        self.client.force_authenticate(user=self.attendee)
        url = reverse("asistencias-list")
        data = {"evento": self.evento_b.id}
        response = self.client.post(url, data)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["status"], "registrada")

    def test_registrar_asistencia_privada_sin_permiso(self):
        # Aseguramos que el evento sea privado
        self.ev_usuario.visibilidad = "privado"
        self.ev_usuario.save()

        # attendee no tiene solicitud aceptada para evento_a (que es privado)
        # Borramos la asistencia que crea el setUp por defecto para que sea un test limpio
        Asistencia.objects.filter(user=self.attendee, evento=self.evento_a).delete()
        self.client.force_authenticate(user=self.attendee)
        url = reverse("asistencias-list")
        data = {"evento": self.evento_a.id}
        response = self.client.post(url, data)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_cambiar_status_asistencia(self):
        self.client.force_authenticate(user=self.attendee)
        # Primero registramos
        Asistencia.objects.get_or_create(
            user=self.attendee, evento=self.evento_b, status="registrada"
        )

        url = reverse("asistencia-detail", kwargs={"evento_id": self.evento_b.id})
        data = {"status": "fallida"}
        response = self.client.patch(url, data)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["status"], "fallida")


# ───────────────────── Próximos eventos ─────────────────────


class ProximosEventosViewTest(_EventsSetupMixin, APITestCase):
    """Tests para GET /api/eventos/proximos/ (issue #109)."""

    def setUp(self):
        super().setUp()
        self.url = reverse("proximos-eventos")

        today = timezone.now().date()
        # evento_futuro_1: fecha_inicio en 10 días
        self.evento_futuro_1 = Evento.objects.create(
            titulo="Festival Futur 1",
            descripcion="Un festival futur",
            modalidad="popular",
            ubicacion=self.ubicacion_bcn,
            precio_entrada="0.00",
            es_gratuito=True,
            fecha_inicio=today + timedelta(days=10),
            fecha_fin=today + timedelta(days=11),
            imagen_url="https://example.com/futur1.jpg",
            activo=True,
        )
        self.evento_futuro_1.categorias.add(self.categoria_trad)

        # evento_futuro_2: fecha_inicio en 30 días (más lejano)
        self.evento_futuro_2 = Evento.objects.create(
            titulo="Festival Futur 2",
            descripcion="Un altre festival",
            modalidad="musica",
            ubicacion=self.ubicacion_gir,
            precio_entrada="5.00",
            es_gratuito=False,
            fecha_inicio=today + timedelta(days=30),
            fecha_fin=today + timedelta(days=30),
            imagen_url="https://example.com/futur2.jpg",
            activo=True,
        )
        self.evento_futuro_2.categorias.add(self.categoria_musica)

        # evento_pasado: fecha_inicio hace 5 días
        self.evento_pasado = Evento.objects.create(
            titulo="Festival Passat",
            descripcion="Ja va passar",
            modalidad="popular",
            ubicacion=self.ubicacion_bcn,
            precio_entrada="0.00",
            es_gratuito=True,
            fecha_inicio=today - timedelta(days=5),
            fecha_fin=today - timedelta(days=4),
            imagen_url="https://example.com/passat.jpg",
            activo=True,
        )

    def _results(self, response):
        """Extrae la lista de resultados gestionando paginación si existe."""
        data = response.data
        if isinstance(data, dict) and "results" in data:
            return data["results"]
        return list(data)

    def test_unauthenticated_returns_401(self):
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_empty_list_when_no_asistencias(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(self._results(response)), 0)

    def test_returns_future_registrada_asistencias(self):
        Asistencia.objects.create(user=self.user, evento=self.evento_futuro_1, status="registrada")
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        results = self._results(response)
        self.assertEqual(len(results), 1)
        self.assertEqual(results[0]["titulo"], "Festival Futur 1")

    def test_completada_asistencias_not_included(self):
        Asistencia.objects.create(user=self.user, evento=self.evento_futuro_1, status="completada")
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(self._results(response)), 0)

    def test_past_events_not_included_even_if_registrada(self):
        Asistencia.objects.create(user=self.user, evento=self.evento_pasado, status="registrada")
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(self._results(response)), 0)

    def test_ordered_by_fecha_inicio_ascending(self):
        Asistencia.objects.create(user=self.user, evento=self.evento_futuro_2, status="registrada")
        Asistencia.objects.create(user=self.user, evento=self.evento_futuro_1, status="registrada")
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        results = self._results(response)
        self.assertEqual(len(results), 2)
        self.assertEqual(results[0]["titulo"], "Festival Futur 1")
        self.assertEqual(results[1]["titulo"], "Festival Futur 2")

    def test_response_shape_has_required_fields(self):
        Asistencia.objects.create(user=self.user, evento=self.evento_futuro_1, status="registrada")
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        item = self._results(response)[0]
        for field in ["evento_id", "titulo", "descripcion", "fecha_inicio", "imagen_url"]:
            self.assertIn(field, item)

    def test_other_user_asistencias_not_visible(self):
        Asistencia.objects.create(
            user=self.other_user, evento=self.evento_futuro_1, status="registrada"
        )
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(self._results(response)), 0)


# ───────────────────── SolicitudParticipantesView ─────────────────────


class SolicitudParticipantesViewTest(APITestCase):
    """Tests for GET /api/eventos-privados/{pk}/solicitudes/participantes/ (CAP-2)."""

    def setUp(self):
        User = get_user_model()
        self.owner = User.objects.create_user(email="owner_part@example.com", password="pass1234")
        self.other = User.objects.create_user(email="other_part@example.com", password="pass1234")
        self.solicitante1 = User.objects.create_user(
            email="sol1_part@example.com", password="pass1234"
        )
        self.solicitante2 = User.objects.create_user(
            email="sol2_part@example.com", password="pass1234"
        )
        self.evento = Evento.objects.create(titulo="Evento Participantes")
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.owner,
            visibilidad="privado",
        )
        self.sol1 = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante1,
            estado="pendiente",
        )
        self.sol2 = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante2,
            estado="aceptada",
        )
        self.url = f"/api/eventos-privados/{self.ev_usuario.pk}/solicitudes/participantes/"

    def test_owner_gets_200_with_all_solicitudes(self):
        self.client.force_authenticate(user=self.owner)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = [item["id"] for item in response.data]
        self.assertIn(self.sol1.id, ids)
        self.assertIn(self.sol2.id, ids)

    def test_owner_response_shape(self):
        self.client.force_authenticate(user=self.owner)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        item = response.data[0]
        for field in ["id", "solicitante_id", "solicitante_username", "estado", "created_at"]:
            self.assertIn(field, item)

    def test_non_owner_gets_403(self):
        self.client.force_authenticate(user=self.other)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_nonexistent_evento_usuario_gets_404(self):
        self.client.force_authenticate(user=self.owner)
        response = self.client.get("/api/eventos-privados/99999/solicitudes/participantes/")
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_unauthenticated_gets_401(self):
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


# ───────────────────── ValidarQrPrivadoView ─────────────────────


class ValidarQrPrivadoViewTest(APITestCase):
    """Tests for POST /api/eventos-privados/{pk}/validar-qr/ (CAP-3)."""

    def setUp(self):
        User = get_user_model()
        self.owner = User.objects.create_user(email="owner_qrv@example.com", password="pass1234")
        self.other = User.objects.create_user(email="other_qrv@example.com", password="pass1234")
        self.solicitante = User.objects.create_user(
            email="sol_qrv@example.com", password="pass1234", username="solicitante_qr"
        )
        self.evento = Evento.objects.create(titulo="Evento QR Validar")
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.owner,
            visibilidad="privado",
        )
        self.token = uuid.uuid4()
        self.sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
            estado="aceptada",
            token_qr=self.token,
            token_qr_usado=False,
        )
        self.url = f"/api/eventos-privados/{self.ev_usuario.pk}/validar-qr/"

    def test_valid_unused_token_returns_valid_true(self):
        self.client.force_authenticate(user=self.owner)
        response = self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data["valid"])
        self.assertIn("nombre", response.data)

    def test_valid_unused_token_sets_usado_true(self):
        self.client.force_authenticate(user=self.owner)
        self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.sol.refresh_from_db()
        self.assertTrue(self.sol.token_qr_usado)

    def test_already_used_token_returns_already_used(self):
        self.sol.token_qr_usado = True
        self.sol.save(update_fields=["token_qr_usado"])
        self.client.force_authenticate(user=self.owner)
        response = self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(response.data["valid"])
        self.assertEqual(response.data["reason"], "already_used")

    def test_unknown_token_returns_invalid(self):
        self.client.force_authenticate(user=self.owner)
        response = self.client.post(self.url, {"token": str(uuid.uuid4())}, format="json")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(response.data["valid"])
        self.assertEqual(response.data["reason"], "invalid")

    def test_token_from_different_event_returns_invalid(self):
        other_evento = Evento.objects.create(titulo="Otro Evento")
        other_eu = EventoUsuario.objects.create(
            evento=other_evento, creador=self.owner, visibilidad="privado"
        )
        self.client.force_authenticate(user=self.owner)
        response = self.client.post(
            f"/api/eventos-privados/{other_eu.pk}/validar-qr/",
            {"token": str(self.token)},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(response.data["valid"])
        self.assertEqual(response.data["reason"], "invalid")

    def test_missing_token_field_returns_400(self):
        self.client.force_authenticate(user=self.owner)
        response = self.client.post(self.url, {}, format="json")
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_non_owner_gets_403(self):
        self.client.force_authenticate(user=self.other)
        response = self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)


# ───────────────────── AsistenciaProximoSerializer token_qr / es_privado ─────────────────────


class AsistenciaProximoSerializerTest(APITestCase):
    """Tests for token_qr and es_privado fields in ProximosEventosView (CAP-4)."""

    def setUp(self):
        User = get_user_model()
        self.user = User.objects.create_user(email="prox_user@example.com", password="pass1234")
        self.owner = User.objects.create_user(email="prox_owner@example.com", password="pass1234")
        self.url = "/api/eventos/proximos/"
        future_date = date.today() + timedelta(days=10)

        # Private event with accepted solicitud
        self.evento_privado = Evento.objects.create(
            titulo="Evento Privado Prox", fecha_inicio=future_date
        )
        self.ev_usuario_priv = EventoUsuario.objects.create(
            evento=self.evento_privado, creador=self.owner, visibilidad="privado"
        )
        self.token_val = uuid.uuid4()
        SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario_priv,
            solicitante=self.user,
            estado="aceptada",
            token_qr=self.token_val,
        )
        Asistencia.objects.create(user=self.user, evento=self.evento_privado, status="registrada")

        # Public event (no EventoUsuario)
        self.evento_publico = Evento.objects.create(
            titulo="Evento Publico Prox", fecha_inicio=future_date
        )
        Asistencia.objects.create(user=self.user, evento=self.evento_publico, status="registrada")

    def _items(self, response):
        data = response.data
        if isinstance(data, dict) and "results" in data:
            return list(data["results"])
        return list(data)

    def test_private_accepted_event_has_token_qr_and_es_privado_true(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        privados = [
            item for item in self._items(response) if item["titulo"] == "Evento Privado Prox"
        ]
        self.assertEqual(len(privados), 1)
        item = privados[0]
        self.assertTrue(item["es_privado"])
        self.assertIsNotNone(item["token_qr"])
        self.assertEqual(item["token_qr"], str(self.token_val))

    def test_public_event_has_es_privado_false_and_token_qr_null(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        publicos = [
            item for item in self._items(response) if item["titulo"] == "Evento Publico Prox"
        ]
        self.assertEqual(len(publicos), 1)
        item = publicos[0]
        self.assertFalse(item["es_privado"])
        self.assertIsNone(item["token_qr"])


# ───────────────────── SolicitudAccesoUpdateView FCM dispatch ─────────────────────


class SolicitudAccesoUpdateFCMTest(APITestCase):
    """Tests for FCM dispatch in SolicitudAccesoUpdateView (CAP-5)."""

    def setUp(self):
        User = get_user_model()
        self.owner = User.objects.create_user(email="owner_fcm@example.com", password="pass1234")
        self.solicitante = User.objects.create_user(
            email="sol_fcm@example.com", password="pass1234"
        )
        self.evento = Evento.objects.create(titulo="Evento FCM Test")
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento, creador=self.owner, visibilidad="privado"
        )
        self.sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.solicitante,
            estado="pendiente",
        )
        self.url = (
            f"/api/eventos-privados/{self.ev_usuario.id}" f"/solicitudes/{self.sol.id}/responder/"
        )

    @patch("events.views.send_push_notification")
    def test_accept_calls_fcm_with_decision_type(self, mock_fcm):
        self.client.force_authenticate(user=self.owner)
        response = self.client.patch(self.url, {"estado": "aceptada"}, format="json")
        self.assertIn(response.status_code, [status.HTTP_200_OK, status.HTTP_204_NO_CONTENT])
        mock_fcm.assert_called_once()
        call_kwargs = mock_fcm.call_args
        n_type = call_kwargs.kwargs.get("n_type") or call_kwargs[1].get("n_type")
        self.assertEqual(n_type, "decision")

    @patch("events.views.send_push_notification")
    def test_accept_generates_token_qr(self, mock_fcm):
        self.client.force_authenticate(user=self.owner)
        self.client.patch(self.url, {"estado": "aceptada"}, format="json")
        self.sol.refresh_from_db()
        self.assertIsNotNone(self.sol.token_qr)

    @patch("events.views.send_push_notification")
    def test_reject_calls_fcm(self, mock_fcm):
        self.client.force_authenticate(user=self.owner)
        response = self.client.patch(self.url, {"estado": "rechazada"}, format="json")
        self.assertIn(response.status_code, [status.HTTP_200_OK, status.HTTP_204_NO_CONTENT])
        mock_fcm.assert_called_once()

    @patch("notifications.services.send_push_notification", side_effect=Exception("FCM error"))
    def test_fcm_failure_does_not_break_response(self, mock_fcm):
        self.client.force_authenticate(user=self.owner)
        response = self.client.patch(self.url, {"estado": "aceptada"}, format="json")
        self.assertIn(response.status_code, [status.HTTP_200_OK, status.HTTP_204_NO_CONTENT])
        self.sol.refresh_from_db()
        self.assertEqual(self.sol.estado, "aceptada")


# ───────────────────── ValidarQrPrivadoView — Asistencia update (T01) ─────────────────────


class ValidarQrPrivadoAsistenciaUpdateTest(APITestCase):
    """
    Tests for Asistencia update after QR validation (REQ-A1-1, REQ-A1-2, REQ-A1-3).
    T01: RED tests written before the fix in ValidarQrPrivadoView (T02).
    """

    def setUp(self):
        User = get_user_model()
        self.owner = User.objects.create_user(
            email="owner_qrasist@example.com", password="pass1234"
        )
        self.participant = User.objects.create_user(
            email="part_qrasist@example.com", password="pass1234"
        )
        self.evento = Evento.objects.create(titulo="Evento QR Asist")
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.owner,
            visibilidad="privado",
        )
        self.token = uuid.uuid4()
        self.sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.participant,
            estado="aceptada",
            token_qr=self.token,
            token_qr_usado=False,
        )
        self.asistencia = Asistencia.objects.create(
            user=self.participant,
            evento=self.evento,
            status="registrada",
        )
        self.url = f"/api/eventos-privados/{self.ev_usuario.pk}/validar-qr/"

    def test_valid_qr_scan_sets_asistencia_completada(self):
        """REQ-A1-1: After valid QR scan, Asistencia.status must be 'completada'."""
        self.client.force_authenticate(user=self.owner)
        self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.asistencia.refresh_from_db()
        self.assertEqual(self.asistencia.status, "completada")

    def test_valid_qr_scan_sets_validated_at(self):
        """REQ-A1-1: After valid QR scan, Asistencia.validated_at must not be null."""
        self.client.force_authenticate(user=self.owner)
        self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.asistencia.refresh_from_db()
        self.assertIsNotNone(self.asistencia.validated_at)

    def test_valid_qr_scan_sets_validation_method_qr(self):
        """REQ-A1-1: After valid QR scan, Asistencia.validation_method must be 'qr'."""
        self.client.force_authenticate(user=self.owner)
        self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.asistencia.refresh_from_db()
        self.assertEqual(self.asistencia.validation_method, "qr")

    def test_missing_asistencia_does_not_crash(self):
        """REQ-A1-3: If no Asistencia exists, view must NOT raise — still return 200 valid:true."""
        self.asistencia.delete()
        self.client.force_authenticate(user=self.owner)
        response = self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data["valid"])

    def test_already_used_qr_returns_already_used_and_does_not_update_asistencia(self):
        """REQ-A1-2 / Scenario A1-S2: Already-used token returns already_used; no second write."""
        self.sol.token_qr_usado = True
        self.sol.save(update_fields=["token_qr_usado"])
        # Pre-set asistencia to a non-completada state to detect spurious writes
        self.asistencia.status = "registrada"
        self.asistencia.validated_at = None
        self.asistencia.save(update_fields=["status", "validated_at"])

        self.client.force_authenticate(user=self.owner)
        response = self.client.post(self.url, {"token": str(self.token)}, format="json")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(response.data["valid"])
        self.assertEqual(response.data["reason"], "already_used")

        self.asistencia.refresh_from_db()
        # Status must NOT have been changed to 'completada'
        self.assertNotEqual(self.asistencia.status, "completada")
        self.assertIsNone(self.asistencia.validated_at)


# ───────────────────── CancelParticipanteView (T05) ─────────────────────


class CancelParticipanteViewTest(APITestCase):
    """
    Tests for DELETE /api/eventos-privados/<eu_id>/participantes/<solicitud_id>/.
    T05: RED tests written before the view is created (T06).
    Covers REQ-A4-1 through REQ-A4-7.
    """

    def setUp(self):
        User = get_user_model()
        self.owner = User.objects.create_user(
            email="owner_cancel@example.com", password="pass1234"
        )
        self.participant = User.objects.create_user(
            email="participant_cancel@example.com", password="pass1234"
        )
        self.other = User.objects.create_user(
            email="other_cancel@example.com", password="pass1234"
        )
        self.evento = Evento.objects.create(titulo="Evento Cancel Test")
        self.ev_usuario = EventoUsuario.objects.create(
            evento=self.evento,
            creador=self.owner,
            visibilidad="privado",
        )
        self.sol = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario,
            solicitante=self.participant,
            estado="aceptada",
        )
        self.asistencia = Asistencia.objects.create(
            user=self.participant,
            evento=self.evento,
            status="registrada",
        )
        self.url = f"/api/eventos-privados/{self.ev_usuario.pk}/participantes/{self.sol.pk}/"

    @patch("events.views.send_push_notification")
    def test_organizer_cancel_accepted_participant_returns_204(self, mock_push):
        """REQ-A4-1, A4-5: Organizer can delete accepted participant — returns 204."""
        self.client.force_authenticate(user=self.owner)
        response = self.client.delete(self.url)
        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)

    @patch("events.views.send_push_notification")
    def test_organizer_cancel_deletes_asistencia(self, mock_push):
        """REQ-A4-5: Asistencia must be deleted after cancel."""
        self.client.force_authenticate(user=self.owner)
        self.client.delete(self.url)
        self.assertFalse(
            Asistencia.objects.filter(user=self.participant, evento=self.evento).exists()
        )

    @patch("events.views.send_push_notification")
    def test_organizer_cancel_deletes_solicitud(self, mock_push):
        """REQ-A4-5: SolicitudAcceso must be deleted after cancel."""
        self.client.force_authenticate(user=self.owner)
        self.client.delete(self.url)
        self.assertFalse(SolicitudAcceso.objects.filter(pk=self.sol.pk).exists())

    @patch("events.views.send_push_notification")
    def test_organizer_cancel_sends_push_notification(self, mock_push):
        """REQ-A4-5: A push notification must be sent to the participant."""
        self.client.force_authenticate(user=self.owner)
        self.client.delete(self.url)
        mock_push.assert_called_once()

    def test_non_owner_gets_403(self):
        """REQ-A4-2 / Scenario A4-S2: Non-owner gets 403."""
        self.client.force_authenticate(user=self.other)
        response = self.client.delete(self.url)
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    @patch("events.views.send_push_notification")
    def test_wrong_solicitud_id_gets_404(self, mock_push):
        """REQ-A4-3 / Scenario A4-S3: solicitud_id not found for this EventoUsuario — 404."""
        # Create another EU with its own solicitud
        other_evento = Evento.objects.create(titulo="Otro Evento")
        other_eu = EventoUsuario.objects.create(
            evento=other_evento, creador=self.owner, visibilidad="privado"
        )
        other_sol = SolicitudAcceso.objects.create(
            evento_usuario=other_eu,
            solicitante=self.participant,
            estado="aceptada",
        )
        url_wrong = f"/api/eventos-privados/{self.ev_usuario.pk}/participantes/{other_sol.pk}/"
        self.client.force_authenticate(user=self.owner)
        response = self.client.delete(url_wrong)
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    @patch("events.views.send_push_notification")
    def test_pending_solicitud_gets_400(self, mock_push):
        """REQ-A4-4 / Scenario A4-S4: Solicitud with estado 'pendiente' — 400."""
        self.sol.estado = "pendiente"
        self.sol.save(update_fields=["estado"])
        self.client.force_authenticate(user=self.owner)
        response = self.client.delete(self.url)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    @patch("events.views.send_push_notification", side_effect=Exception("FCM down"))
    def test_push_failure_does_not_block_deletion(self, mock_push):
        """REQ-A4-6: Push notification failure must NOT prevent deletion — 204 still returned."""
        self.client.force_authenticate(user=self.owner)
        response = self.client.delete(self.url)
        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(SolicitudAcceso.objects.filter(pk=self.sol.pk).exists())
        self.assertFalse(
            Asistencia.objects.filter(user=self.participant, evento=self.evento).exists()
        )
