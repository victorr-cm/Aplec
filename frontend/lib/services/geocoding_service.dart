import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class GeocodingResult {
  final String name;
  final String address;
  final LatLng location;
  final String? city;
  final String? road;
  final String? houseNumber;
  final String? postcode;

  GeocodingResult({
    required this.name,
    required this.address,
    required this.location,
    this.city,
    this.road,
    this.houseNumber,
    this.postcode,
  });

  String get streetAddress {
    if (road == null) return name;
    if (houseNumber != null) return '$road, $houseNumber';
    return road!;
  }

  String get provinceFromPostcode {
    if (postcode == null || postcode!.length < 2) return 'Barcelona';
    switch (postcode!.substring(0, 2)) {
      case '08':
        return 'Barcelona';
      case '17':
        return 'Girona';
      case '25':
        return 'Lleida';
      case '43':
        return 'Tarragona';
      default:
        return 'Barcelona';
    }
  }
}

class GeocodingService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org/search';
  static const String _reverseUrl =
      'https://nominatim.openstreetmap.org/reverse';
  static const Map<String, String> _headers = {'User-Agent': 'AplecApp/1.0'};

  final http.Client _client;

  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<GeocodingResult>> searchAddress(String query) async {
    if (query.length < 3) return [];

    try {
      final uri = Uri.parse(
        '$_baseUrl?format=json&q=${Uri.encodeComponent(query)}'
        '&limit=5&addressdetails=1'
        '&countrycodes=es'
        '&viewbox=0.15,42.87,3.35,40.52&bounded=1'
        '&accept-language=ca',
      );
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data
            .map((item) => _parseResult(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error en geocoding: $e');
    }
    return [];
  }

  Future<GeocodingResult?> reverseGeocode(LatLng location) async {
    try {
      final uri = Uri.parse(
        '$_reverseUrl?format=json'
        '&lat=${location.latitude}&lon=${location.longitude}'
        '&addressdetails=1&accept-language=ca',
      );
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return _parseResult(data, overrideLocation: location);
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error en reverse geocoding: $e');
    }
    return null;
  }

  GeocodingResult _parseResult(
    Map<String, dynamic> item, {
    LatLng? overrideLocation,
  }) {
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

    final location =
        overrideLocation ??
        LatLng(
          double.parse(item['lat'].toString()),
          double.parse(item['lon'].toString()),
        );

    return GeocodingResult(
      name: name.toString(),
      address: item['display_name']?.toString() ?? '',
      location: location,
      city: city?.toString(),
      road: addressData?['road']?.toString(),
      houseNumber: addressData?['house_number']?.toString(),
      postcode: addressData?['postcode']?.toString(),
    );
  }
}
