import 'package:equatable/equatable.dart';

class EventModel extends Equatable {
  final String id;
  final String title;
  final String date;
  final String imageUrl;
  final String location;
  final String category;
  final double price;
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
    this.latitude,
    this.longitude,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: (json['id'] ?? '').toString(),
      title: json['title'] ?? '',
      date: json['date'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      location: json['location'] ?? '',
      category: json['category'] ?? '',
      price: (json['price'] ?? 0.0).toDouble(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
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
    latitude,
    longitude,
  ];

  @override
  String toString() => 'Event: $title ($date)';
}
