from django.contrib.auth import get_user_model
from django.db.utils import IntegrityError
from django.test import TestCase

from events.models import Evento, Ubicacion
from feed.models import SwipeEvent

User = get_user_model()


class SwipeEventModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="test@example.com", password="password123")
        self.ubicacion = Ubicacion.objects.create(ciudad="Barcelona")
        self.evento = Evento.objects.create(titulo="Concierto Test", ubicacion=self.ubicacion)

    def test_create_swipe_event(self):
        swipe = SwipeEvent.objects.create(user=self.user, event=self.evento, direction="like")
        self.assertEqual(swipe.direction, "like")
        self.assertEqual(str(swipe), f"{self.user} like {self.evento}")

    def test_unique_together_constraint(self):
        SwipeEvent.objects.create(user=self.user, event=self.evento, direction="like")
        with self.assertRaises(IntegrityError):
            SwipeEvent.objects.create(user=self.user, event=self.evento, direction="dislike")
