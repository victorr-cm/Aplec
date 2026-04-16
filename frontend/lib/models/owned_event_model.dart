class OwnedEventModel {
  final int eventoUsuarioId;
  final int eventoId;
  final String title;
  final String description;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final int maxParticipantes;
  final String visibilidad;

  const OwnedEventModel({
    required this.eventoUsuarioId,
    required this.eventoId,
    required this.title,
    required this.description,
    required this.fechaInicio,
    required this.fechaFin,
    required this.maxParticipantes,
    required this.visibilidad,
  });
}
