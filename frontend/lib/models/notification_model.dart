class NotificationModel {
  final int id;
  final String tipo;
  final String mensaje;
  final bool leida;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.tipo,
    required this.mensaje,
    required this.leida,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as int,
      tipo: (json['tipo'] ?? '').toString(),
      mensaje: (json['mensaje'] ?? '').toString(),
      leida: (json['leida'] as bool?) ?? false,
      createdAt: DateTime.parse(json['created_at'].toString()),
    );
  }

  /// Returns a copy with leida set to true.
  NotificationModel markRead() {
    return NotificationModel(
      id: id,
      tipo: tipo,
      mensaje: mensaje,
      leida: true,
      createdAt: createdAt,
    );
  }
}
