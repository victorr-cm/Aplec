import 'package:equatable/equatable.dart';
import '../utils/media_url.dart';

class EventModel extends Equatable {
  final String id;
  final String title;
  final String? subtitle;
  final String? description;
  final String date;
  final String? endDate;
  final String? schedule;
  final String imageUrl;
  final String location;
  final String? address;
  final String category;
  final double price;
  final bool isFree;
  final bool isPrivate;
  final bool hideDates;
  final bool isPermanent;
  final String? modality;
  final String? urlWeb;
  final String? urlEntrades;
  final String? ticketButtonLabel;
  final double? latitude;
  final double? longitude;
  final String? comarca;

  const EventModel({
    required this.id,
    required this.title,
    this.subtitle,
    this.description,
    required this.date,
    this.endDate,
    this.schedule,
    required this.imageUrl,
    required this.location,
    this.address,
    required this.category,
    this.price = 0.0,
    this.isFree = false,
    this.isPrivate = false,
    this.hideDates = false,
    this.isPermanent = false,
    this.modality,
    this.urlWeb,
    this.urlEntrades,
    this.ticketButtonLabel,
    this.latitude,
    this.longitude,
    this.comarca,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final ubicacion = json['ubicacion'] as Map<String, dynamic>?;
    return EventModel(
      id: (json['id'] ?? '').toString(),
      title: json['title'] ?? json['titulo'] ?? '',
      subtitle: json['subtitulo'] as String?,
      description: json['descripcion'] as String?,
      date: (json['date'] ?? json['fecha_inicio'] ?? '').toString(),
      endDate: json['fecha_fin']?.toString(),
      schedule: json['horario'] as String?,
      imageUrl: resolveMediaUrl(
        json['imageUrl'] as String? ?? json['imagen_url'] as String?,
      ),
      location:
          json['location'] ??
          (ubicacion != null ? ubicacion['ciudad'] ?? '' : ''),
      address: ubicacion?['direccion'] as String?,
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
      isFree: json['es_gratuito'] == true,
      isPrivate: json['es_privado'] == true,
      hideDates: json['ocultar_fechas'] == true,
      isPermanent: json['es_permanente'] == true,
      modality: json['modalidad'] as String?,
      urlWeb: json['url_web'] as String?,
      urlEntrades: json['url_entrades'] as String?,
      ticketButtonLabel: json['nom_boto_entrades'] as String?,
      latitude: double.tryParse(
        (json['latitude'] ??
                json['lat'] ??
                (ubicacion != null ? ubicacion['latitud'] : null))
            .toString(),
      ),
      longitude: double.tryParse(
        (json['longitude'] ??
                json['lon'] ??
                (ubicacion != null ? ubicacion['longitud'] : null))
            .toString(),
      ),
      comarca: ubicacion?['comarca'] as String?,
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
    subtitle,
    description,
    date,
    endDate,
    schedule,
    imageUrl,
    location,
    address,
    category,
    price,
    isFree,
    isPrivate,
    hideDates,
    isPermanent,
    modality,
    urlWeb,
    urlEntrades,
    ticketButtonLabel,
    latitude,
    longitude,
    comarca,
  ];

  @override
  String toString() => 'Event: $title ($date)';
}
