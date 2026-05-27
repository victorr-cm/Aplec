import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';
import 'package:aplec/services/geocoding_service.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockHttpClient mockClient;
  late GeocodingService service;

  setUpAll(() {
    registerFallbackValue(Uri.parse('http://localhost'));
  });

  setUp(() {
    mockClient = MockHttpClient();
    service = GeocodingService(client: mockClient);
  });

  group('GeocodingResult helpers', () {
    test('streetAddress formats road and house number', () {
      final result = GeocodingResult(
        name: 'Plaça',
        address: 'Plaça Catalunya, Barcelona',
        location: const LatLng(41.39, 2.17),
        road: 'Carrer Major',
        houseNumber: '12',
      );
      expect(result.streetAddress, 'Carrer Major, 12');
    });

    test('streetAddress returns road only when no house number', () {
      final result = GeocodingResult(
        name: 'Plaça',
        address: 'addr',
        location: const LatLng(41.0, 2.0),
        road: 'Carrer Major',
      );
      expect(result.streetAddress, 'Carrer Major');
    });

    test('streetAddress falls back to name when no road', () {
      final result = GeocodingResult(
        name: 'Plaça Catalunya',
        address: 'addr',
        location: const LatLng(41.0, 2.0),
      );
      expect(result.streetAddress, 'Plaça Catalunya');
    });

    test('provinceFromPostcode maps Catalan prefixes', () {
      expect(
        GeocodingResult(
          name: 'x',
          address: 'a',
          location: const LatLng(0, 0),
          postcode: '08001',
        ).provinceFromPostcode,
        'Barcelona',
      );
      expect(
        GeocodingResult(
          name: 'x',
          address: 'a',
          location: const LatLng(0, 0),
          postcode: '17001',
        ).provinceFromPostcode,
        'Girona',
      );
      expect(
        GeocodingResult(
          name: 'x',
          address: 'a',
          location: const LatLng(0, 0),
          postcode: '25001',
        ).provinceFromPostcode,
        'Lleida',
      );
      expect(
        GeocodingResult(
          name: 'x',
          address: 'a',
          location: const LatLng(0, 0),
          postcode: '43001',
        ).provinceFromPostcode,
        'Tarragona',
      );
      expect(
        GeocodingResult(
          name: 'x',
          address: 'a',
          location: const LatLng(0, 0),
        ).provinceFromPostcode,
        'Barcelona',
      );
    });
  });

  group('GeocodingService.searchAddress', () {
    test('returns empty list for short queries', () async {
      final results = await service.searchAddress('ab');
      expect(results, isEmpty);
      verifyNever(() => mockClient.get(any(), headers: any(named: 'headers')));
    });

    test('parses successful search response', () async {
      final body = jsonEncode([
        {
          'lat': '41.3851',
          'lon': '2.1734',
          'display_name': 'Barcelona, Catalunya, España',
          'address': {
            'road': 'La Rambla',
            'city': 'Barcelona',
            'postcode': '08002',
          },
        },
      ]);

      when(
        () => mockClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response(body, 200));

      final results = await service.searchAddress('Barcelona');

      expect(results, hasLength(1));
      expect(results.first.city, 'Barcelona');
      expect(results.first.road, 'La Rambla');
      expect(results.first.location.latitude, closeTo(41.3851, 0.001));
    });

    test('returns empty list on non-200 response', () async {
      when(
        () => mockClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('error', 500));

      final results = await service.searchAddress('Barcelona');
      expect(results, isEmpty);
    });

    test('returns empty list on network error', () async {
      when(
        () => mockClient.get(any(), headers: any(named: 'headers')),
      ).thenThrow(Exception('network'));

      final results = await service.searchAddress('Barcelona');
      expect(results, isEmpty);
    });
  });

  group('GeocodingService.reverseGeocode', () {
    test('parses successful reverse geocode response', () async {
      final body = jsonEncode({
        'lat': '41.3851',
        'lon': '2.1734',
        'display_name': 'Plaça Catalunya, Barcelona',
        'address': {
          'road': 'Plaça Catalunya',
          'city': 'Barcelona',
          'postcode': '08002',
        },
      });

      when(
        () => mockClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response(body, 200));

      final result = await service.reverseGeocode(
        const LatLng(41.3851, 2.1734),
      );

      expect(result, isNotNull);
      expect(result!.city, 'Barcelona');
      expect(result.location.latitude, 41.3851);
    });

    test('returns null on failure', () async {
      when(
        () => mockClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response('error', 404));

      final result = await service.reverseGeocode(const LatLng(0, 0));
      expect(result, isNull);
    });
  });
}
