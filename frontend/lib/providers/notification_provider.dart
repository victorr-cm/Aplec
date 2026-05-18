import 'dart:async';
import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../services/private_event_service.dart';

/// Modelo de una solicitud de acceso pendiente con datos del evento.
class SolicitudNotificacion {
  final int solicitudId;
  final int eventoUsuarioId;
  final String eventTitle;
  final int solicitanteId;
  final String? solicitanteUsername;
  final DateTime? createdAt;

  const SolicitudNotificacion({
    required this.solicitudId,
    required this.eventoUsuarioId,
    required this.eventTitle,
    required this.solicitanteId,
    this.solicitanteUsername,
    this.createdAt,
  });

  @override
  bool operator ==(Object other) =>
      other is SolicitudNotificacion && other.solicitudId == solicitudId;

  @override
  int get hashCode => solicitudId.hashCode;
}

/// Provider que hace polling periódico para detectar nuevas solicitudes
/// de acceso a los eventos privados del usuario autenticado.
///
/// Uso:
/// ```dart
/// context.watch<NotificationProvider>().pendingRequests
/// ```
class NotificationProvider extends ChangeNotifier {
  final PrivateEventService _service;
  final NotificationService _notificationService;

  /// Intervalo de polling (30 segundos).
  static const _pollInterval = Duration(seconds: 30);

  Timer? _timer;
  bool _active = false;

  /// Lista plana de todas las solicitudes pendientes a través de todos los
  /// eventos privados del usuario.
  List<SolicitudNotificacion> _pending = const [];
  List<SolicitudNotificacion> get pendingRequests => _pending;

  /// Set de IDs de solicitudes que el usuario ya ha visto (para detectar nuevas).
  final Set<int> _seenIds = {};

  /// Lista de solicitudes NUEVAS (no vistas aún) para mostrar la notificación.
  List<SolicitudNotificacion> _newRequests = const [];
  List<SolicitudNotificacion> get newRequests => _newRequests;

  bool get hasNew => _newRequests.isNotEmpty;
  int get totalPending => _pending.length;

  /// Historial de notificaciones del backend (para NotificationsScreen).
  List<NotificationModel> _notifications = const [];
  List<NotificationModel> get notifications => _notifications;

  NotificationProvider({
    PrivateEventService? service,
    NotificationService? notificationService,
  }) : _service = service ?? PrivateEventService(),
       _notificationService =
           notificationService ?? NotificationService();

  // ──────────────────────────────────────────────
  //  Ciclo de vida
  // ──────────────────────────────────────────────

  /// Arranca el polling. Llámalo cuando el usuario se autentique.
  void start() {
    if (_active) return;
    _active = true;
    _poll(); // primera llamada inmediata
    _timer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  /// Para el polling. Llámalo al hacer logout.
  void stop() {
    _active = false;
    _timer?.cancel();
    _timer = null;
    _pending = const [];
    _newRequests = const [];
    _seenIds.clear();
    notifyListeners();
  }

  // ──────────────────────────────────────────────
  //  Lógica de polling
  // ──────────────────────────────────────────────

  Future<void> _poll() async {
    try {
      // 1. Obtener todos los eventos privados del usuario.
      final myEvents = await _service.getMyEvents();
      final privateEvents = myEvents.where(
        (e) => (e['visibilidad'] ?? '').toString() == 'privado',
      );

      // 2. Para cada evento privado, pedir solicitudes recibidas.
      final allRequests = <SolicitudNotificacion>[];

      for (final ev in privateEvents) {
        final eventoUsuarioId = _toInt(ev['id']);
        if (eventoUsuarioId == 0) continue;

        // Obtenemos el título del evento (puede ser nulo si no hay detalle).
        final eventoId = _toInt(ev['evento']);
        String eventTitle = 'Evento #$eventoId';
        try {
          final detail = await _service.getEventDetail(eventoId);
          eventTitle = (detail['titulo'] ?? eventTitle).toString();
        } catch (_) {}

        try {
          final solicitudes = await _service.getReceivedRequests(
            eventoUsuarioId,
          );
          for (final sol in solicitudes) {
            allRequests.add(
              SolicitudNotificacion(
                solicitudId: _toInt(sol['id']),
                eventoUsuarioId: eventoUsuarioId,
                eventTitle: eventTitle,
                solicitanteId: _toInt(sol['solicitante']),
                solicitanteUsername:
                    sol['solicitante_username']?.toString() ??
                    sol['username']?.toString(),
                createdAt: sol['created_at'] != null
                    ? DateTime.tryParse(sol['created_at'].toString())
                    : null,
              ),
            );
          }
        } catch (_) {
          // Si un evento falla, seguimos con los demás.
        }
      }

      // 3. Detectar solicitudes nuevas (no vistas antes).
      final newOnes = allRequests
          .where((s) => !_seenIds.contains(s.solicitudId))
          .toList();

      _pending = allRequests;
      _newRequests = newOnes;
      notifyListeners();
    } catch (_) {
      // Silenciosamente ignoramos errores de red en el polling.
    }
  }

  // ──────────────────────────────────────────────
  //  Acciones
  // ──────────────────────────────────────────────

  /// Marca todas las solicitudes actuales como vistas (limpia el badge).
  void markAllSeen() {
    for (final s in _pending) {
      _seenIds.add(s.solicitudId);
    }
    _newRequests = const [];
    notifyListeners();
  }

  /// Responde a una solicitud y actualiza la lista local.
  Future<bool> respond({
    required int eventoUsuarioId,
    required int solicitudId,
    required String estado, // 'aceptada' | 'rechazada'
  }) async {
    final result = await _service.respondToRequest(
      eventoUsuarioId: eventoUsuarioId,
      solicitudId: solicitudId,
      estado: estado,
    );

    if (result['success'] == true) {
      // Eliminar de la lista local sin esperar al siguiente poll.
      _seenIds.add(solicitudId);
      _pending = _pending.where((s) => s.solicitudId != solicitudId).toList();
      _newRequests = _newRequests
          .where((s) => s.solicitudId != solicitudId)
          .toList();
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Fuerza un refresco manual del polling.
  Future<void> refresh() => _poll();

  // ──────────────────────────────────────────────
  //  Notificaciones del backend (historial)
  // ──────────────────────────────────────────────

  /// Carga el historial de notificaciones del backend.
  Future<void> fetchNotifications() async {
    try {
      final result = await _notificationService.getNotifications();
      _notifications = result;
      notifyListeners();
    } catch (_) {
      // Silently ignore errors — stale list is kept.
    }
  }

  /// Marca una notificación como leída y actualiza el estado local.
  Future<void> markAsRead(int id) async {
    try {
      await _notificationService.markAsRead(id);
      _notifications = _notifications
          .map((n) => n.id == id ? n.markRead() : n)
          .toList();
      notifyListeners();
    } catch (_) {
      // Silently ignore errors.
    }
  }

  // ──────────────────────────────────────────────
  //  Helpers
  // ──────────────────────────────────────────────

  int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
