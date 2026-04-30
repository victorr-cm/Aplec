from datetime import date

from django.contrib.auth import get_user_model

from rest_framework import status
from rest_framework.test import APITestCase

from events.models import (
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

        User = get_user_model()
        self.user = User.objects.create_user(
            email="testuser@example.com",
            password="password123",
        )
        self.other_user = User.objects.create_user(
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
            "ubicacion_lat": "41.3851",
            "ubicacion_lon": "2.1734",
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
            "ubicacion_lat": "41.3851",
            "ubicacion_lon": "2.1734",
        }
        response = self.client.post("/api/eventos-privados/", data, format="json")
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_editar_siendo_creador_ok(self):
        """Tests: editar siendo creador -> 200"""
        self.client.force_authenticate(user=self.user)
        ubi = Ubicacion.objects.create(latitud="41.3851", longitud="2.1734")
        evento = Evento.objects.create(
            titulo="Original", fecha_inicio=date(2030, 1, 1), ubicacion=ubi, tipo="usuario"
        )
        EventoUsuario.objects.create(evento=evento, creador=self.user, visibilidad="privado")

        url_update = f"/api/eventos-privados/{evento.id}/"
        data_update = {"titulo": "Evento Editado", "fecha_inicio": "2030-10-10"}

        response_update = self.client.put(url_update, data_update, format="json")
        self.assertEqual(response_update.status_code, status.HTTP_200_OK)
        evento.refresh_from_db()
        self.assertEqual(evento.titulo, "Evento Editado")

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
