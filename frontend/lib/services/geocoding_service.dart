import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class GeocodingResult {
  final String name; // Nombre corto (ej. calle)
  final String address; // Dirección completa
  final LatLng location;
  final String? city;

  GeocodingResult({
    required this.name,
    required this.address,
    required this.location,
    this.city,
  });
}

class GeocodingService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org/search';

  Future<List<GeocodingResult>> searchAddress(String query) async {
    if (query.length < 3) return [];

    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl?format=json&q=${Uri.encodeComponent(query)}&limit=5&addressdetails=1',
        ),
        headers: {
          'User-Agent':
              'AplecApp/1.0', // Nominatim requiere un User-Agent identificativo
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((item) {
          final addressData = item['address'] as Map<String, dynamic>?;
          final city =
              addressData?['city'] ??
              addressData?['town'] ??
              addressData?['village'] ??
              addressData?['municipality'];

          final name =
              addressData?['road'] ??
              addressData?['amenity'] ??
              addressData?['house_number'] ??
              item['name'] ??
              item['display_name']?.toString().split(',').first ??
              '';

          return GeocodingResult(
            name: name.toString(),
            address: item['display_name'] ?? '',
            location: LatLng(
              double.parse(item['lat']),
              double.parse(item['lon']),
            ),
            city: city?.toString(),
          );
        }).toList();
      }
    } catch (e) {
      print('Error en geocoding: $e');
    }
    return [];
  }

  Future<String?> reverseGeocode(LatLng location) async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=${location.latitude}&lon=${location.longitude}&addressdetails=1',
        ),
        headers: {
          'User-Agent': 'AplecApp/1.0',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['display_name'] as String?;
      }
    } catch (e) {
      print('Error en reverse geocoding: $e');
    }
    return null;
  }
}
