import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'api_service.dart';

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

class HistorialPage {
  final int totalCount;
  final List<HistorialEventoModel> events;
  final bool hasNext;

  const HistorialPage({
    required this.totalCount,
    required this.events,
    required this.hasNext,
  });
}

/// Service that communicates with GET /api/eventos/historial/
class HistorialEventsService {
  static final HistorialEventsService _instance =
      HistorialEventsService._internal();

  factory HistorialEventsService() => _instance;

  HistorialEventsService._internal() : _api = ApiService();

  HistorialEventsService.forTesting(this._api);

  final ApiService _api;

  /// Fetches only the first page and returns the total count from the envelope.
  /// Cheap: transfers at most PAGE_SIZE rows.
  Future<int> getCount({String? comarca}) async {
    final page = await getHistorialPage(page: 1, comarca: comarca);
    return page.totalCount;
  }

  /// Returns one page of historial events.
  /// [page] is 1-based. [comarca] optionally filters by comarca name.
  Future<HistorialPage> getHistorialPage({
    int page = 1,
    String? comarca,
  }) async {
    final params = StringBuffer('?page=$page');
    if (comarca != null && comarca.isNotEmpty) {
      params.write('&comarca=${Uri.encodeComponent(comarca)}');
    }
    try {
      final response = await _api.get(
        '/eventos/historial/$params',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final int totalCount = decoded['count'] as int? ?? 0;
        final bool hasNext = decoded['next'] != null;
        final List<dynamic> items = decoded['results'] as List? ?? [];
        return HistorialPage(
          totalCount: totalCount,
          events: items
              .map(
                (e) => HistorialEventoModel.fromJson(e as Map<String, dynamic>),
              )
              .toList(),
          hasNext: hasNext,
        );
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
