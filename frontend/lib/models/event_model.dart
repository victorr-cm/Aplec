import 'package:equatable/equatable.dart';

class EventModel extends Equatable {
  final String id;
  final String title;
  final String date;
  final String imageUrl;
  final String location;
  final String category;
  final double price;
  final bool isPrivate;
  final double? latitude;
  final double? longitude;

  const EventModel({
    required this.id,
    required this.title,
    required this.date,
    required this.imageUrl,
    required this.location,
    required this.category,
    this.price = 0.0,
    this.isPrivate = false,
    this.latitude,
    this.longitude,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: (json['id'] ?? '').toString(),
      title: json['title'] ?? json['titulo'] ?? '',
      date: (json['date'] ?? json['fecha_inicio'] ?? '').toString(),
      imageUrl: json['imageUrl'] ?? json['imagen_url'] ?? '',
      location:
          json['location'] ??
          (json['ubicacion'] != null ? json['ubicacion']['ciudad'] ?? '' : ''),
      category:
          json['category'] ??
          (json['categorias'] != null && (json['categorias'] as List).isNotEmpty
              ? json['categorias'][0]['nombre'] ?? ''
              : ''),
      price:
          double.tryParse(
            (json['price'] ?? json['precio'] ?? 0.0).toString(),
          ) ??
          0.0,
      isPrivate: json['es_privado'] == true,
      latitude: double.tryParse(
        (json['latitude'] ??
                json['lat'] ??
                (json['ubicacion'] != null
                    ? json['ubicacion']['latitud']
                    : null))
            .toString(),
      ),
      longitude: double.tryParse(
        (json['longitude'] ??
                json['lon'] ??
                (json['ubicacion'] != null
                    ? json['ubicacion']['longitud']
                    : null))
            .toString(),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date': date,
    'imageUrl': imageUrl,
    'location': location,
    'category': category,
    'price': price,
    'latitude': latitude,
    'longitude': longitude,
  };

  @override
  List<Object?> get props => [
    id,
    title,
    date,
    imageUrl,
    location,
    category,
    price,
        isPrivate,
    latitude,
    longitude,
  ];

  @override
  String toString() => 'Event: $title ($date)';
}
