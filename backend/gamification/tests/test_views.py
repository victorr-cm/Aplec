from django.contrib.auth import get_user_model
from django.test import TestCase

from rest_framework import status
from rest_framework.test import APIClient

from events.models import Asistencia, Categoria, Evento, EventoUsuario, Ubicacion
from gamification.models import Badge, UserBadge

User = get_user_model()


class UserBadgeProgressViewTest(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = User.objects.create_user(email="user@test.com", password="password")
        self.other_user = User.objects.create_user(email="other@test.com", password="password")

        # Las migraciones cargan insignias; se eliminan para aislar el test
        Badge.objects.all().delete()

        # Create Badge
        self.badge_musica_1 = Badge.objects.create(
            name="Música Bronce",
            category="musica",
            level="bronce",
            required_events=1,
            description="Una asistencia a evento de música.",
        )
        self.badge_musica_2 = Badge.objects.create(
            name="Música Plata",
            category="musica",
            level="plata",
            required_events=3,
            description="Tres asistencias a eventos de música.",
        )

        # Create Category
        self.cat_musica = Categoria.objects.create(nombre="Música")

        # Create Events
        self.evento = Evento.objects.create(
            titulo="Concierto de Rock",
            tipo="presencial",
            es_gratuito=True,
            activo=True,
        )
        self.evento.categorias.add(self.cat_musica)

        # Create EventoUsuario
        self.evento_usuario = EventoUsuario.objects.create(
            evento=self.evento, creador=self.other_user, estado_moderacion="aprobado"
        )

    def test_progress_unauthenticated(self):
        response = self.client.get("/api/usuarios/me/insignias/")
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_progress_authenticated_no_events(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/usuarios/me/insignias/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        data = response.json()
        self.assertEqual(len(data["categories"]), 1)

        musica_cat = next(c for c in data["categories"] if c["category"] == "musica")
        bronce = next(b for b in musica_cat["badges"] if b["name"] == "Música Bronce")
        self.assertEqual(bronce["progress"]["current"], 0)
        self.assertFalse(bronce["earned"])
        self.assertIsNone(bronce["earned_at"])

    def test_progress_auto_unlock_badges(self):
        # User attends 1 event
        Asistencia.objects.create(user=self.user, evento=self.evento, status="completada")

        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/usuarios/me/insignias/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        data = response.json()

        musica_cat = next(c for c in data["categories"] if c["category"] == "musica")
        bronce = next(b for b in musica_cat["badges"] if b["name"] == "Música Bronce")
        plata = next(b for b in musica_cat["badges"] if b["name"] == "Música Plata")

        # User has 1 attendance
        self.assertEqual(bronce["progress"]["current"], 1)
        self.assertEqual(plata["progress"]["current"], 1)

        # Bronce requires 1, so it should be earned now!
        self.assertTrue(bronce["earned"])
        self.assertIsNotNone(bronce["earned_at"])

        # Plata requires 3, so not earned
        self.assertFalse(plata["earned"])
        self.assertIsNone(plata["earned_at"])

        # Check DB to assure the object was actually created
        self.assertTrue(
            UserBadge.objects.filter(user=self.user, badge=self.badge_musica_1).exists()
        )
        self.assertFalse(
            UserBadge.objects.filter(user=self.user, badge=self.badge_musica_2).exists()
        )

    def test_progress_multiple_events(self):
        for i in range(3):
            ev = Evento.objects.create(
                titulo=f"Concierto de Rock {i}",
                tipo="presencial",
                es_gratuito=True,
                activo=True,
            )
            ev.categorias.add(self.cat_musica)

            EventoUsuario.objects.create(
                evento=ev, creador=self.other_user, estado_moderacion="aprobado"
            )
            Asistencia.objects.create(user=self.user, evento=ev, status="completada")

        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/usuarios/me/insignias/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        data = response.json()

        musica_cat = next(c for c in data["categories"] if c["category"] == "musica")
        bronce = next(b for b in musica_cat["badges"] if b["name"] == "Música Bronce")
        plata = next(b for b in musica_cat["badges"] if b["name"] == "Música Plata")

        # Expect 3 attendances
        self.assertEqual(bronce["progress"]["current"], 3)
        self.assertEqual(plata["progress"]["current"], 3)

        # Both acquired
        self.assertTrue(bronce["earned"])
        self.assertTrue(plata["earned"])

    def test_progress_complex_accents_gastronomia(self):
        # Create Gastronomia Badge
        Badge.objects.create(
            name="Gourmet",
            category="gastronomia",
            level="bronce",
            required_events=1,
            description="Comida rica.",
        )
        cat_gastro = Categoria.objects.create(nombre="Gastronomía")

        ev = Evento.objects.create(titulo="Festa del Calçot", tipo="presencial", activo=True)
        ev.categorias.add(cat_gastro)
        EventoUsuario.objects.create(
            evento=ev, creador=self.other_user, estado_moderacion="aprobado"
        )
        Asistencia.objects.create(user=self.user, evento=ev, status="completada")

        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/usuarios/me/insignias/")
        data = response.json()

        gastro_cat = next(c for c in data["categories"] if c["category"] == "gastronomia")
        gourmet = next(b for b in gastro_cat["badges"] if b["name"] == "Gourmet")
        self.assertEqual(gourmet["progress"]["current"], 1)
        self.assertTrue(gourmet["earned"])

    def test_progress_persistence_idempotent(self):
        # Earn once
        Asistencia.objects.create(user=self.user, evento=self.evento, status="completada")
        self.client.force_authenticate(user=self.user)

        # First call creates the UserBadge
        response1 = self.client.get("/api/usuarios/me/insignias/")
        self.assertEqual(response1.status_code, status.HTTP_200_OK)
        self.assertTrue(
            UserBadge.objects.filter(user=self.user, badge=self.badge_musica_1).exists()
        )

        # Second call should not crash and should see it already earned
        response2 = self.client.get("/api/usuarios/me/insignias/")
        self.assertEqual(response2.status_code, status.HTTP_200_OK)
        data2 = response2.json()
        musica_cat = next(c for c in data2["categories"] if c["category"] == "musica")
        bronce = next(b for b in musica_cat["badges"] if b["name"] == "Música Bronce")
        self.assertTrue(bronce["earned"])


class UserRankingViewTest(TestCase):
    def setUp(self):
        self.client = APIClient()

        # Usuarios
        self.user1 = User.objects.create_user(
            email="user1@test.com", username="user1", password="password"
        )
        self.user2 = User.objects.create_user(
            email="user2@test.com", username="user2", password="password"
        )
        self.user3 = User.objects.create_user(
            email="user3@test.com", username="user3", password="password"
        )

        # Ubicaciones
        self.ubi_bcn = Ubicacion.objects.create(comarca="Barcelonès", ciudad="Barcelona")
        self.ubi_maresme = Ubicacion.objects.create(comarca="Maresme", ciudad="Mataró")

        # Categorías
        self.cat_musica = Categoria.objects.create(nombre="Música")
        self.cat_deporte = Categoria.objects.create(nombre="Deporte")

        # Eventos
        self.ev1 = Evento.objects.create(
            titulo="Concierto BCN", ubicacion=self.ubi_bcn, activo=True
        )
        self.ev1.categorias.add(self.cat_musica)

        self.ev2 = Evento.objects.create(titulo="Basket BCN", ubicacion=self.ubi_bcn, activo=True)
        self.ev2.categorias.add(self.cat_deporte)

        self.ev3 = Evento.objects.create(
            titulo="Concierto Maresme", ubicacion=self.ubi_maresme, activo=True
        )
        self.ev3.categorias.add(self.cat_musica)

        # Asistencias
        # User 1: 3 asistencias (2 musica, 1 deporte) (2 BCN, 1 Maresme)
        Asistencia.objects.create(user=self.user1, evento=self.ev1, status="completada")
        Asistencia.objects.create(user=self.user1, evento=self.ev2, status="completada")
        Asistencia.objects.create(user=self.user1, evento=self.ev3, status="completada")

        # User 2: 2 asistencias (1 musica, 1 deporte) (2 BCN)
        Asistencia.objects.create(user=self.user2, evento=self.ev1, status="completada")
        Asistencia.objects.create(user=self.user2, evento=self.ev2, status="completada")

        # User 3: 1 asistencia (1 musica) (1 BCN)
        Asistencia.objects.create(user=self.user3, evento=self.ev1, status="completada")

    def test_global_ranking(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.get("/api/rankings/global/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.json()

        self.assertEqual(len(data["ranking"]), 3)
        self.assertEqual(data["ranking"][0]["user_id"], self.user1.id)
        self.assertEqual(data["ranking"][0]["puntuacion"], 3)
        self.assertEqual(data["ranking"][1]["user_id"], self.user2.id)
        self.assertEqual(data["ranking"][1]["puntuacion"], 2)
        self.assertEqual(data["ranking"][2]["user_id"], self.user3.id)
        self.assertEqual(data["ranking"][2]["puntuacion"], 1)

        self.assertEqual(data["user_ranking"]["posicion"], 1)

    def test_comarca_ranking(self):
        self.client.force_authenticate(user=self.user2)

        # Ranking en Maresme: Solo user1 tiene asistencias
        response = self.client.get("/api/rankings/comarca/", {"comarca": "Maresme"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.json()

        self.assertEqual(data["ranking"][0]["user_id"], self.user1.id)
        self.assertEqual(data["ranking"][0]["puntuacion"], 1)

        # user2 debería tener puntuación 0 en Maresme
        self.assertEqual(data["user_ranking"]["puntuacion"], 0)
        # Posición 2 (user1 es pos 1, user3 tiene 0 pero user2 va después por username)
        # En mi código: order_by("-asistencias_count", "username")
        # user2 vs user3 -> user2 < user3 alfabéticamente
        self.assertEqual(data["user_ranking"]["posicion"], 2)

    def test_categoria_ranking(self):
        self.client.force_authenticate(user=self.user3)

        # Ranking en Deporte: user1(1), user2(1), user3(0)
        response = self.client.get("/api/rankings/categoria/", {"categoria": "Deporte"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.json()

        self.assertEqual(data["ranking"][0]["puntuacion"], 1)
        self.assertEqual(data["ranking"][1]["puntuacion"], 1)
        self.assertEqual(data["user_ranking"]["puntuacion"], 0)
        self.assertEqual(data["user_ranking"]["posicion"], 3)

    def test_ranking_options(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.get("/api/rankings/options/")
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        data = response.json()

        self.assertIn("Barcelonès", data["comarcas"])
        self.assertIn("Maresme", data["comarcas"])

        cat_names = [c["nombre"] for c in data["categorias"]]
        self.assertIn("Música", cat_names)
        self.assertIn("Deporte", cat_names)
