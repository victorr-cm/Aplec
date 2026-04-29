from django.contrib.auth import get_user_model
from django.test import TestCase

from rest_framework.test import APIRequestFactory

from events.models import Evento, Ubicacion
from feed.serializers import FeedEventSerializer, SwipeEventSerializer

User = get_user_model()


class SerializersTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(email="test@example.com", password="password123")
        self.ubicacion = Ubicacion.objects.create(ciudad="Barcelona")
        self.evento = Evento.objects.create(titulo="Evento Serializer", ubicacion=self.ubicacion)
        self.factory = APIRequestFactory()

    def test_swipe_event_serializer(self):
        data = {"event": self.evento.id, "direction": "like"}
        request = self.factory.post("/api/swipes/")
        request.user = self.user

        serializer = SwipeEventSerializer(data=data, context={"request": request})
        self.assertTrue(serializer.is_valid())
        swipe = serializer.save()
        self.assertEqual(swipe.user, self.user)
        self.assertEqual(swipe.direction, "like")

    def test_feed_event_serializer_fields(self):
        self.evento.puntuacion = 100
        self.evento.distancia = 5.5
        serializer = FeedEventSerializer(self.evento)

        self.assertIn("puntuacion", serializer.data)
        self.assertIn("distancia", serializer.data)
        self.assertEqual(serializer.data["puntuacion"], 100)
        self.assertEqual(serializer.data["distancia"], 5.5)
