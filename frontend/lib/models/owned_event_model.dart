class OwnedEventModel {
  final int eventoUsuarioId;
  final int eventoId;
  final String title;
  final String description;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final int maxParticipantes;
  final String visibilidad;
  final String direccion;
  final String municipio;
  final String codigoPostal;
  final String provincia;
  final String? imagenUrl;
  final bool ocultarFechas;
  final bool esPermanente;
  final String? modalidad;
  final String? categoriaNombre;
  final int? categoriaId;
  final String? ciudad;
  final double? lat;
  final double? lon;

  const OwnedEventModel({
    required this.eventoUsuarioId,
    required this.eventoId,
    required this.title,
    required this.description,
    required this.fechaInicio,
    required this.fechaFin,
    required this.maxParticipantes,
    required this.visibilidad,
    this.direccion = '',
    this.municipio = '',
    this.codigoPostal = '',
    this.provincia = '',
    this.imagenUrl,
    this.ocultarFechas = false,
    this.esPermanente = false,
    this.modalidad,
    this.categoriaNombre,
    this.categoriaId,
    this.ciudad,
    this.lat,
    this.lon,
  });

  bool get isPrivate => visibilidad == 'privado';

  factory OwnedEventModel.fromMisEventosJson(Map<String, dynamic> raw) {
    final eventoUsuarioId = _toInt(raw['id']);
    final eventoId = _toInt(raw['evento_id']);
    final maxParticipantes = _toInt(raw['max_participantes']);
    final visibilidad = (raw['visibilidad'] ?? '').toString();
    final title = (raw['titulo'] ?? 'Evento #$eventoId').toString();
    final description = (raw['descripcion'] ?? '').toString();
    final fechaInicio = _parseDate(raw['fecha_inicio']);
    final fechaFin = _parseDate(raw['fecha_fin']);
    final imagenUrl = raw['imagen_url']?.toString();
    final ocultarFechas = raw['ocultar_fechas'] == true;
    final esPermanente = raw['es_permanente'] == true;
    final modalidad = raw['modalidad']?.toString();

    final ubicacion = raw['ubicacion'] as Map<String, dynamic>? ?? {};
    final direccion = (ubicacion['direccion'] ?? '').toString();
    final municipio = (ubicacion['ciudad'] ?? ubicacion['municipio'] ?? '')
        .toString();
    final codigoPostal = (ubicacion['codigo_postal'] ?? '').toString();
    final provincia = (ubicacion['region'] ?? '').toString();
    final ciudad = ubicacion['ciudad']?.toString();

    final categorias = raw['categorias'] as List<dynamic>?;
    final categoriaNombre = categorias != null && categorias.isNotEmpty
        ? (categorias.first['nombre'] as String?)
        : null;
    final categoriaId = categorias != null && categorias.isNotEmpty
        ? (categorias.first['id'] as int?)
        : null;

    final lat = double.tryParse(
      (ubicacion['lat'] ?? ubicacion['ubicacion_lat'] ?? '').toString(),
    );
    final lon = double.tryParse(
      (ubicacion['lon'] ?? ubicacion['ubicacion_lon'] ?? '').toString(),
    );

    return OwnedEventModel(
      eventoUsuarioId: eventoUsuarioId,
      eventoId: eventoId,
      title: title,
      description: description,
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      maxParticipantes: maxParticipantes,
      visibilidad: visibilidad,
      direccion: direccion,
      municipio: municipio,
      codigoPostal: codigoPostal,
      provincia: provincia,
      imagenUrl: imagenUrl,
      ocultarFechas: ocultarFechas,
      esPermanente: esPermanente,
      modalidad: modalidad,
      categoriaNombre: categoriaNombre,
      categoriaId: categoriaId,
      ciudad: ciudad,
      lat: lat,
      lon: lon,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
