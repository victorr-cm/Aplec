import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'api_service.dart';

/// Model for a single entry in the event history (uses MisEventosSerializer shape).
class HistorialEventoModel {
  final int id;
  final int eventoId;
  final String titulo;
  final String descripcion;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final String? imagenUrl;
  final String? ciudad;
  final String? categoria;
  final String visibilidad;
  final bool ocultarFechas;
  final bool esPermanente;
  final String? modalidad;

  const HistorialEventoModel({
    required this.id,
    required this.eventoId,
    required this.titulo,
    required this.descripcion,
    this.fechaInicio,
    this.fechaFin,
    this.imagenUrl,
    this.ciudad,
    this.categoria,
    required this.visibilidad,
    this.ocultarFechas = false,
    this.esPermanente = false,
    this.modalidad,
  });

  factory HistorialEventoModel.fromJson(Map<String, dynamic> json) {
    final ubicacion = json['ubicacion'] as Map<String, dynamic>?;
    final categorias = json['categorias'] as List<dynamic>?;
    return HistorialEventoModel(
      id: _toInt(json['id']),
      eventoId: _toInt(json['evento_id']),
      titulo: (json['titulo'] ?? '').toString(),
      descripcion: (json['descripcion'] ?? '').toString(),
      fechaInicio: _parseDate(json['fecha_inicio']),
      fechaFin: _parseDate(json['fecha_fin']),
      imagenUrl: json['imagen_url'] as String?,
      ciudad: ubicacion?['ciudad'] as String?,
      categoria: categorias != null && categorias.isNotEmpty
          ? (categorias.first['nombre'] as String?)
          : null,
      visibilidad: (json['visibilidad'] ?? '').toString(),
      ocultarFechas: json['ocultar_fechas'] == true,
      esPermanente: json['es_permanente'] == true,
      modalidad: json['modalidad'] as String?,
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }
}

/// Service that communicates with GET /api/eventos/historial/
class HistorialEventsService {
  static final HistorialEventsService _instance =
      HistorialEventsService._internal();

  factory HistorialEventsService() => _instance;

  HistorialEventsService._internal() : _api = ApiService();

  HistorialEventsService.forTesting(this._api);

  final ApiService _api;

  /// Returns the list of past events the authenticated user has attended/organised.
  /// Throws an [Exception] on network or server errors.
  /// [comarca] — optional filter: returns only events in that comarca.
  Future<List<HistorialEventoModel>> getHistorial({String? comarca}) async {
    final query = StringBuffer('?page_size=1000');
    if (comarca != null && comarca.isNotEmpty) {
      query.write('&comarca=${Uri.encodeComponent(comarca)}');
    }
    try {
      final response = await _api.get(
        '/eventos/historial/$query',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final List<dynamic> items = decoded is List
            ? decoded
            : (decoded['results'] as List? ?? []);
        return items
            .map(
              (e) => HistorialEventoModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }

      if (response.statusCode == 401) {
        throw Exception('No autenticado. Por favor, inicia sesión.');
      }

      throw Exception(
        'Error del servidor (${response.statusCode}). Intenta nuevamente.',
      );
    } on SocketException {
      throw Exception('Sin conexión a internet.');
    } on TimeoutException {
      throw Exception('La solicitud tardó demasiado. Intenta nuevamente.');
    }
  }
}
