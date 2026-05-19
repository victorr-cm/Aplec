import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_service.dart';

class ProximoEventoModel {
  final int id;
  final int eventoId;
  final String titulo;
  final String descripcion;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final String? imagenUrl;
  final String? ciudad;
  final String? categoria;
  final String? tokenQr;
  final bool esPrivado;
  final bool ocultarFechas;
  final bool esPermanente;
  final String? modalidad;
  final bool tokenQrUsat;

  const ProximoEventoModel({
    required this.id,
    required this.eventoId,
    required this.titulo,
    required this.descripcion,
    this.fechaInicio,
    this.fechaFin,
    this.imagenUrl,
    this.ciudad,
    this.categoria,
    this.tokenQr,
    this.esPrivado = false,
    this.ocultarFechas = false,
    this.esPermanente = false,
    this.modalidad,
    this.tokenQrUsat = false,
  });

  factory ProximoEventoModel.fromJson(Map<String, dynamic> json) {
    final ubicacion = json['ubicacion'] as Map<String, dynamic>?;
    final categorias = json['categorias'] as List<dynamic>?;
    return ProximoEventoModel(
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
      tokenQr: json['token_qr'] as String?,
      esPrivado: (json['es_privado'] as bool?) ?? false,
      ocultarFechas: json['ocultar_fechas'] == true,
      esPermanente: json['es_permanente'] == true,
      modalidad: json['modalidad'] as String?,
      tokenQrUsat: (json['token_qr_usado'] as bool?) ?? false,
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

class ProximosEventsService {
  static final ProximosEventsService _instance =
      ProximosEventsService._internal();

  factory ProximosEventsService() => _instance;

  ProximosEventsService._internal() : _api = ApiService();

  ProximosEventsService.forTesting(this._api);

  final ApiService _api;

  Future<List<ProximoEventoModel>> getProximos() async {
    try {
      final response = await _api.get('/eventos/proximos/', requiresAuth: true);

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final List<dynamic> items = decoded is List
            ? decoded
            : (decoded['results'] as List? ?? []);
        return items
            .map((e) => ProximoEventoModel.fromJson(e as Map<String, dynamic>))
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
