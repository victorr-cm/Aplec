from datetime import date, timedelta

from django.contrib.auth import get_user_model
from django.urls import reverse

from rest_framework import status
from rest_framework.test import APITestCase

from events.models import (
    Categoria,
    Evento,
    EventoGuardado,
    EventoUsuario,
    SolicitudAcceso,
    Ubicacion,
)
from feed.models import SwipeEvent

User = get_user_model()


class FeedViewsTest(APITestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            email="user@example.com",
            password="password123",
            location_lat=41.3851,  # Barcelona
            location_lon=2.1734,
        )
        self.cat_musica = Categoria.objects.create(nombre="Música")
        self.cat_teatre = Categoria.objects.create(nombre="Teatre")

        # Vincular categoría preferida
        self.user.preferred_categories.add(self.cat_musica)

        self.client.force_authenticate(user=self.user)
        self.url_feed = reverse("event-feed")
        self.url_swipe = reverse("swipe-create")

    def test_feed_excludes_swiped_events(self):
        evento1 = Evento.objects.create(titulo="Evento 1")
        evento2 = Evento.objects.create(titulo="Evento 2")

        # Hacer swipe a evento 1
        SwipeEvent.objects.create(user=self.user, event=evento1, direction="like")

        response = self.client.get(self.url_feed)
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        # Solo debería aparecer el evento 2
        event_ids = [e["id"] for e in response.data]
        self.assertIn(evento2.id, event_ids)
        self.assertNotIn(evento1.id, event_ids)

    def test_feed_excludes_own_events(self):
        # Evento creado por el propio usuario
        ev_propio = Evento.objects.create(titulo="Mi gran evento")
        EventoUsuario.objects.create(evento=ev_propio, creador=self.user)

        response = self.client.get(self.url_feed)
        event_ids = [e["id"] for e in response.data]
        self.assertNotIn(ev_propio.id, event_ids)

    def test_feed_filters_past_events(self):
        ayer = date.today() - timedelta(days=1)
        ev_pasado = Evento.objects.create(titulo="Evento Pasado", fecha_fin=ayer)
        ev_futuro = Evento.objects.create(
            titulo="Evento Futuro", fecha_fin=date.today() + timedelta(days=1)
        )
        ev_sin_fin = Evento.objects.create(titulo="Evento Permanente", fecha_fin=None)

        response = self.client.get(self.url_feed)
        event_ids = [e["id"] for e in response.data]

        self.assertNotIn(ev_pasado.id, event_ids)
        self.assertIn(ev_futuro.id, event_ids)
        self.assertIn(ev_sin_fin.id, event_ids)

    def test_feed_scoring_by_category(self):
        # Evento con categoría preferida (Música)
        evento_pref = Evento.objects.create(titulo="Concierto Rock")
        evento_pref.categorias.add(self.cat_musica)

        # Evento con otra categoría
        evento_otro = Evento.objects.create(titulo="Obra Teatre")
        evento_otro.categorias.add(self.cat_teatre)

        response = self.client.get(self.url_feed)
        results = response.data

        # El de música debería tener más puntuación (+50) y salir primero
        self.assertEqual(results[0]["id"], evento_pref.id)
        self.assertEqual(results[0]["puntuacion"], 50)
        self.assertEqual(results[1]["puntuacion"], 0)

    def test_scoring_by_attendance_history(self):
        # Creamos un evento al que el usuario ASISTIÓ (Solicitud aceptada) en el pasado
        otro_user = User.objects.create_user(email="otro@ex.com", password="password")
        ev_asistido = Evento.objects.create(titulo="Cine antiguo")
        ev_asistido.categorias.add(self.cat_teatre)
        ev_u = EventoUsuario.objects.create(evento=ev_asistido, creador=otro_user)
        SolicitudAcceso.objects.create(
            evento_usuario=ev_u, solicitante=self.user, estado="aceptada"
        )

        # Nuevo evento de la misma categoría (Teatre)
        ev_nuevo = Evento.objects.create(titulo="Teatro nuevo")
        ev_nuevo.categorias.add(self.cat_teatre)

        response = self.client.get(self.url_feed)
        # El score de ev_nuevo debería tener +30 por el historial
        self.assertEqual(response.data[0]["id"], ev_nuevo.id)
        self.assertEqual(response.data[0]["puntuacion"], 30)

    def test_scoring_by_recent_likes(self):
        # Usuario dio LIKE a un evento de música ayer
        ev_like = Evento.objects.create(titulo="Concierto Pasado")
        ev_like.categorias.add(self.cat_musica)
        SwipeEvent.objects.create(user=self.user, event=ev_like, direction="like")

        # Nuevo evento de música
        ev_nuevo = Evento.objects.create(titulo="Nuevo Concierto")
        ev_nuevo.categorias.add(self.cat_musica)

        response = self.client.get(self.url_feed)
        # Score = 50 (preferida) + 20 (recent like) = 70
        self.assertEqual(response.data[0]["puntuacion"], 70)

    def test_distance_thresholds(self):
        # Usuario está en Barcelona (41.3851, 2.1734)

        # A 5km (+40 puntos)
        ub_5km = Ubicacion.objects.create(latitud=41.40, longitud=2.20)
        Evento.objects.create(titulo="5km", ubicacion=ub_5km)

        # A 25km (+20 puntos)
        ub_25km = Ubicacion.objects.create(latitud=41.55, longitud=2.40)
        Evento.objects.create(titulo="25km", ubicacion=ub_25km)

        # A 100km (0 puntos bonus)
        ub_100km = Ubicacion.objects.create(latitud=42.30, longitud=3.00)
        Evento.objects.create(titulo="100km", ubicacion=ub_100km)

        response = self.client.get(self.url_feed)
        scores = {e["titulo"]: e["puntuacion"] for e in response.data}

        self.assertEqual(scores["5km"], 40)
        self.assertEqual(scores["25km"], 20)
        self.assertEqual(scores["100km"], 0)

    def test_empty_feed(self):
        Evento.objects.all().delete()
        response = self.client.get(self.url_feed)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 0)

    def test_feed_excludes_saved_events(self):
        evento_guardado = Evento.objects.create(titulo="Guardado")
        EventoGuardado.objects.create(usuario=self.user, evento=evento_guardado)

        response = self.client.get(self.url_feed)
        event_ids = [e["id"] for e in response.data]
        self.assertNotIn(evento_guardado.id, event_ids)

    def test_scoring_by_saved_events_history(self):
        # El usuario guardó un evento de Teatre en el pasado
        ev_viejo = Evento.objects.create(titulo="Teatro viejo")
        ev_viejo.categorias.add(self.cat_teatre)
        EventoGuardado.objects.create(usuario=self.user, evento=ev_viejo)

        # Nuevo evento de Teatre
        ev_nuevo = Evento.objects.create(titulo="Teatro nuevo")
        ev_nuevo.categorias.add(self.cat_teatre)

        response = self.client.get(self.url_feed)
        # Score = +40 (saved history)
        self.assertEqual(response.data[0]["id"], ev_nuevo.id)
        self.assertEqual(response.data[0]["puntuacion"], 40)

    def test_create_swipe_saves_event_on_like(self):
        evento = Evento.objects.create(titulo="Swipe & Save")
        data = {"event": evento.id, "direction": "like"}
        response = self.client.post(self.url_swipe, data)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        # Verificar que se guardó en favoritos automáticamente
        self.assertTrue(EventoGuardado.objects.filter(usuario=self.user, evento=evento).exists())

    def test_create_swipe_does_not_save_on_dislike(self):
        evento = Evento.objects.create(titulo="Swipe Dislike")
        data = {"event": evento.id, "direction": "dislike"}
        response = self.client.post(self.url_swipe, data)
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

        # NO debe guardarse en favoritos
        self.assertFalse(EventoGuardado.objects.filter(usuario=self.user, evento=evento).exists())
