from django.test import TestCase

from events.utils.geo import haversine_distance


class HaversineTest(TestCase):
    def test_haversine_distance(self):
        # Coordinates for Camp Nou (lat: 41.3809, lon: 2.1228)
        # and Sagrada Familia (lat: 41.4036, lon: 2.1744)
        dist = haversine_distance(41.3809, 2.1228, 41.4036, 2.1744)
        # The distance is approximately 4980 meters
        self.assertTrue(4900 < dist < 5000)

    def test_haversine_distance_same_point(self):
        dist = haversine_distance(41.3809, 2.1228, 41.3809, 2.1228)
        self.assertEqual(dist, 0)
