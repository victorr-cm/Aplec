from datetime import date

from django.contrib.auth import get_user_model

from rest_framework import status
from rest_framework.test import APITestCase

from .models import Categoria, Evento, EventoDataset, EventoUsuario, SolicitudAcceso, Ubicacion


class EventsApiTests(APITestCase):
    def setUp(self):

        self.categoria_trad = Categoria.objects.create(nombre="Tradicional", activa=True)
        self.categoria_musica = Categoria.objects.create(nombre="Musica", activa=True)
        self.categoria_inactiva = Categoria.objects.create(nombre="Oculta", activa=False)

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

        self.user = get_user_model().objects.create_user(
            email="testuser@example.com", password="password123"
        )
        self.other_user = get_user_model().objects.create_user(
            email="otheruser@example.com", password="password123"
        )
        self.ev_usuario = EventoUsuario.objects.create(evento=self.evento_a, creador=self.user)

    def _ids_from_results(self, response):
        return [item["id"] for item in response.data["results"]]

    def test_get_categorias_sin_auth(self):
        response = self.client.get("/api/categorias/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        nombres = [item["nombre"] for item in response.data]
        self.assertIn("Tradicional", nombres)
        self.assertIn("Musica", nombres)
        self.assertNotIn("Oculta", nombres)

    def test_eventos_listado_basico_paginado(self):
        response = self.client.get("/api/eventos/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIn("count", response.data)
        self.assertIn("results", response.data)
        ids = self._ids_from_results(response)
        self.assertIn(self.evento_a.id, ids)
        self.assertIn(self.evento_b.id, ids)
        self.assertIn(self.evento_c.id, ids)
        self.assertNotIn(self.evento_inactivo.id, ids)

    def test_eventos_search_titulo_descripcion(self):
        response = self.client.get("/api/eventos/?search=jazz")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_eventos_filtro_categoria_multiple(self):
        url = (
            f"/api/eventos/"
            f"?categoria={self.categoria_trad.id}"
            f"&categoria={self.categoria_musica.id}"
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_b.id, self.evento_c.id})

    def test_eventos_filtro_ciudad(self):
        response = self.client.get("/api/eventos/?ciudad=barc")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})

    def test_eventos_filtro_comarca(self):
        response = self.client.get("/api/eventos/?comarca=giron")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_eventos_filtro_rango_fechas(self):
        response = self.client.get("/api/eventos/?fecha_desde=2026-05-15&fecha_hasta=2026-05-31")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_b.id])

    def test_eventos_filtro_precio_max(self):
        response = self.client.get("/api/eventos/?precio_max=10")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(set(ids), {self.evento_a.id, self.evento_c.id})

    def test_eventos_filtro_es_gratuito(self):
        response = self.client.get("/api/eventos/?es_gratuito=true")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_a.id])

    def test_eventos_filtros_combinados(self):
        url = (
            f"/api/eventos/?categoria={self.categoria_musica.id}&"
            "ciudad=barcelona&precio_max=15&es_gratuito=false"
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_c.id])

    def test_eventos_ordering_fecha_inicio(self):
        response = self.client.get("/api/eventos/?ordering=fecha_inicio")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_a.id, self.evento_b.id, self.evento_c.id])

    def test_eventos_ordering_precio_alias(self):
        response = self.client.get("/api/eventos/?ordering=precio_entrada")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = self._ids_from_results(response)
        self.assertEqual(ids, [self.evento_a.id, self.evento_c.id, self.evento_b.id])

    def test_evento_detail_ok(self):
        response = self.client.get(f"/api/eventos/{self.evento_b.id}/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["id"], self.evento_b.id)
        self.assertEqual(response.data["titulo"], "Concert Jazz")
        self.assertIsNotNone(response.data["ubicacion"])
        self.assertGreaterEqual(len(response.data["categorias"]), 1)
        self.assertIsNotNone(response.data["dataset"])
        self.assertEqual(response.data["dataset"]["external_id"], "ext-123")

    def test_evento_detail_404(self):
        response = self.client.get("/api/eventos/999999/")
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_create_evento_usuario_anonimo_falla(self):
        """Un usuario no identificado no puede crear eventos (403)"""
        data = {"evento": self.evento_a.id, "max_participantes": 5}
        response = self.client.post("/api/eventos/usuario/", data)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_create_evento_usuario_autenticado_ok(self):
        """Un usuario autenticado puede crear un evento"""
        self.client.force_authenticate(user=self.user)
        data = {"evento": self.evento_a.id, "visibilidad": "publico", "max_participantes": 20}
        response = self.client.post("/api/eventos/usuario/", data)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["creador"], self.user.id)

    def test_mis_eventos_solo_muestra_propios(self):
        """El listado 'mis-eventos' debe filtrar por el usuario logueado"""
        # Creamos uno para mi usuario y otro para otro
        EventoUsuario.objects.create(evento=self.evento_a, creador=self.user)
        EventoUsuario.objects.create(evento=self.evento_b, creador=self.other_user)

        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/eventos/mis-eventos/")

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        # Debería haber 2 resultados (el de setUp y el nuevo)
        self.assertEqual(len(response.data["results"]), 2)

    def test_solicitar_acceso_ok(self):
        """Un usuario puede solicitar unirse a un evento de otro"""
        self.client.force_authenticate(user=self.other_user)
        data = {"evento_usuario": self.ev_usuario.id}
        response = self.client.post("/api/eventos/solicitar/", data)

        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["solicitante"], self.other_user.id)
        self.assertEqual(response.data["estado"], "pendiente")

    def test_solicitar_acceso_duplicado_falla(self):
        """No se permite pedir entrar dos veces al mismo evento (unique_together)"""
        SolicitudAcceso.objects.create(evento_usuario=self.ev_usuario, solicitante=self.other_user)

        self.client.force_authenticate(user=self.other_user)
        data = {"evento_usuario": self.ev_usuario.id}
        response = self.client.post("/api/eventos/solicitar/", data)

        # Debe fallar por la restricción de base de datos / validación del serializer
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_ver_solicitudes_recibidas_solo_mostradas_al_dueno(self):
        """Solo el creador del evento debe ver quién ha solicitado entrar"""
        SolicitudAcceso.objects.create(evento_usuario=self.ev_usuario, solicitante=self.other_user)

        # 1. El dueño (self.user) sí las ve
        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/eventos/solicitudes/recibidas/")
        self.assertEqual(len(response.data["results"]), 1)

        # 2. Otro usuario (self.other_user) no ve nada (aunque él sea el solicitante)
        self.client.force_authenticate(user=self.other_user)
        response = self.client.get("/api/eventos/solicitudes/recibidas/")
        self.assertEqual(len(response.data["results"]), 0)

    def test_responder_solicitud_ok_por_dueno(self):
        """El dueño del evento puede aceptar una solicitud"""
        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario, solicitante=self.other_user
        )

        self.client.force_authenticate(user=self.user)
        data = {"estado": "aceptada"}
        url = f"/api/eventos/solicitudes/{solicitud.id}/responder/"
        response = self.client.patch(url, data)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["estado"], "aceptada")
        self.assertIsNotNone(response.data["responded_at"])

    def test_responder_solicitud_falla_por_no_dueno(self):
        """Un usuario NO dueño no puede aceptar solicitudes de otros"""
        # Evento de 'user', solicitud de 'other_user'
        solicitud = SolicitudAcceso.objects.create(
            evento_usuario=self.ev_usuario, solicitante=self.other_user
        )

        # Tercer usuario intenta "hackear" la respuesta
        hacker = get_user_model().objects.create_user(email="hacker@example.com", password="123")
        self.client.force_authenticate(user=hacker)

        data = {"estado": "aceptada"}
        url = f"/api/eventos/solicitudes/{solicitud.id}/responder/"
        response = self.client.patch(url, data)

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
