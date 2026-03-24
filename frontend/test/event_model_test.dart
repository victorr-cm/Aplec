import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/event_model.dart';

void main() {
  group('EventModel Tests', () {
    test('Should parse English CamelCase JSON correctly', () {
      final json = {
        'id': '1',
        'title': 'Test Event',
        'date': '2024-05-20',
        'imageUrl': 'http://image.com',
        'location': 'Barcelona',
        'category': 'Music',
        'price': 10.5,
        'latitude': 41.38,
        'longitude': 2.17,
      };

      final event = EventModel.fromJson(json);

      expect(event.id, '1');
      expect(event.title, 'Test Event');
      expect(event.price, 10.5);
      expect(event.latitude, 41.38);
    });

    test('Should parse Spanish SnakeCase JSON (from Backend) correctly', () {
      final json = {
        'id': 100,
        'titulo': 'Evento Backend',
        'fecha_inicio': '2026-09-01',
        'imagen_url': 'http://backend.com/img.jpg',
        'ubicacion': {
          'ciudad': 'Lleida',
          'latitud': '41.61',
          'longitud': '0.62'
        },
        'categorias': [
          {'id': 1, 'nombre': 'Cultura'}
        ],
        'precio': '15.00',
      };

      final event = EventModel.fromJson(json);

      expect(event.id, '100');
      expect(event.title, 'Evento Backend');
      expect(event.date, '2026-09-01');
      expect(event.location, 'Lleida');
      expect(event.category, 'Cultura');
      expect(event.price, 15.0);
      expect(event.latitude, 41.61);
      expect(event.longitude, 0.62);
    });

    test('Should handle null coordinates and missing fields gracefully', () {
      final json = {
        'id': 1,
        'titulo': 'Minimal Event',
      };

      final event = EventModel.fromJson(json);

      expect(event.title, 'Minimal Event');
      expect(event.latitude, isNull);
      expect(event.location, '');
      expect(event.category, '');
    });

    test('toJson should return correct map', () {
      const event = EventModel(
        id: '1',
        title: 'Title',
        date: 'Date',
        imageUrl: 'URL',
        location: 'Loc',
        category: 'Cat',
        price: 5.0,
        latitude: 10.0,
        longitude: 20.0,
      );

      final json = event.toJson();

      expect(json['id'], '1');
      expect(json['title'], 'Title');
      expect(json['price'], 5.0);
    });
  });
}
