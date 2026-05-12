from datetime import date, timedelta

from django.contrib.auth import get_user_model
from django.test import TestCase

from events.models import Asistencia, Evento, Ubicacion
from gamification.models import Badge, UserBadge

User = get_user_model()


class SpecialBadgeSignalsTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="test@example.com", password="password123")
        self.ubicacion = Ubicacion.objects.create(venue="Test Venue", comarca="Barcelonès")

        # Crear insignias especiales
        self.badge_racha = Badge.objects.create(
            name="Racha Fines de Semana",
            description="3 findes seguidos",
            category="otros",
            level="bronce",
            required_events=0,
            is_special=True,
            condition_type="racha_fines_semana",
            condition_value={"weeks": 3},
        )

        self.badge_madrugada = Badge.objects.create(
            name="Noctámbulo",
            description="Evento de madrugada",
            category="otros",
            level="bronce",
            required_events=0,
            is_special=True,
            condition_type="evento_madrugada",
        )

        self.badge_comarcas = Badge.objects.create(
            name="Explorador",
            description="3 comarcas distintas",
            category="otros",
            level="bronce",
            required_events=0,
            is_special=True,
            condition_type="n_comarcas",
            condition_value={"n": 3},
        )

    def test_racha_fines_semana(self):
        # Crear eventos en 3 fines de semana consecutivos
        # Encontrar el próximo sábado
        today = date.today()
        proximo_sabado = today + timedelta(days=(5 - today.weekday() + 7) % 7)

        for i in range(3):
            fecha = proximo_sabado + timedelta(weeks=i)
            evento = Evento.objects.create(titulo=f"Evento Finde {i}", fecha_inicio=fecha)
            Asistencia.objects.create(user=self.user, evento=evento, status="completada")

        # Verificar que la insignia se otorgó
        self.assertTrue(UserBadge.objects.filter(user=self.user, badge=self.badge_racha).exists())

    def test_evento_madrugada(self):
        evento = Evento.objects.create(
            titulo="Evento Nocturno", horario="A partir de las 23:30h", fecha_inicio=date.today()
        )
        Asistencia.objects.create(user=self.user, evento=evento, status="completada")

        self.assertTrue(
            UserBadge.objects.filter(user=self.user, badge=self.badge_madrugada).exists()
        )

    def test_n_comarcas(self):
        comarcas = ["Osona", "Bages", "Gironès"]
        for c in comarcas:
            ubi = Ubicacion.objects.create(venue=f"Lugar {c}", comarca=c)
            evento = Evento.objects.create(
                titulo=f"Evento en {c}", ubicacion=ubi, fecha_inicio=date.today()
            )
            Asistencia.objects.create(user=self.user, evento=evento, status="completada")

        self.assertTrue(
            UserBadge.objects.filter(user=self.user, badge=self.badge_comarcas).exists()
        )
