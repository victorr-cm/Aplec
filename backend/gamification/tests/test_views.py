from django.contrib.auth import get_user_model
from django.test import TestCase

from rest_framework import status
from rest_framework.test import APIClient

from events.models import Categoria, Evento, EventoUsuario, SolicitudAcceso
from gamification.models import Badge, UserBadge

User = get_user_model()


class UserBadgeProgressViewTest(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = User.objects.create_user(email="user@test.com", password="password")
        self.other_user = User.objects.create_user(email="other@test.com", password="password")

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
        SolicitudAcceso.objects.create(
            evento_usuario=self.evento_usuario, solicitante=self.user, estado="aceptada"
        )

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

            ev_usr = EventoUsuario.objects.create(
                evento=ev, creador=self.other_user, estado_moderacion="aprobado"
            )
            SolicitudAcceso.objects.create(
                evento_usuario=ev_usr, solicitante=self.user, estado="aceptada"
            )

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
        ev_usr = EventoUsuario.objects.create(
            evento=ev, creador=self.other_user, estado_moderacion="aprobado"
        )
        SolicitudAcceso.objects.create(
            evento_usuario=ev_usr, solicitante=self.user, estado="aceptada"
        )

        self.client.force_authenticate(user=self.user)
        response = self.client.get("/api/usuarios/me/insignias/")
        data = response.json()

        gastro_cat = next(c for c in data["categories"] if c["category"] == "gastronomia")
        gourmet = next(b for b in gastro_cat["badges"] if b["name"] == "Gourmet")
        self.assertEqual(gourmet["progress"]["current"], 1)
        self.assertTrue(gourmet["earned"])

    def test_progress_persistence_idempotent(self):
        # Earn once
        SolicitudAcceso.objects.create(
            evento_usuario=self.evento_usuario, solicitante=self.user, estado="aceptada"
        )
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
