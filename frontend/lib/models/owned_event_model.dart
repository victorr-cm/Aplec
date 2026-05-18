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
  });
}
