import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/event_model.dart';
import '../services/api_service.dart';
import '../services/api_service_filtros.dart';

class EventProvider extends ChangeNotifier {
  final ApiService _apiService;
  final ApiServiceFiltros _filtrosService;

  final List<EventModel> _eventsToday = [];
  final List<EventModel> _eventsWeekly = [];
  final List<EventModel> _mapEvents = [];
  final List<EventModel> _recommendedEvents = [];
  bool _isLoadingRecommended = false;

  // Categories
  final List<Map<String, dynamic>> _categories = [];
  final Map<int, List<EventModel>> _eventsByCategory = {};
  bool _isLoadingCategories = false;

  // In-memory event cache: id -> EventModel
  final Map<String, EventModel> _cache = {};

  // Map bbox cache: cache_key -> (timestamp, events)
  final Map<String, (DateTime, List<EventModel>)> _mapCache = {};
  static const int _mapCacheMaxEntries = 10;
  static const Duration _mapCacheTtl = Duration(minutes: 2);

  // TTL cache timestamps for home-screen loads (default, no-filter calls)
  DateTime? _lastRecommendedAt;
  DateTime? _lastCategoriesAt;
  DateTime? _lastEventsAt;
  static const Duration _tabCacheTtl = Duration(minutes: 5);

  /// Returns true if [lastLoad] is recent enough to skip a network call.
  bool _isFresh(DateTime? lastLoad) =>
      lastLoad != null && DateTime.now().difference(lastLoad) < _tabCacheTtl;

  /// Force the next home-screen loads to refetch (e.g. pull-to-refresh).
  void invalidateHomeCache() {
    _lastRecommendedAt = null;
    _lastCategoriesAt = null;
    _lastEventsAt = null;
  }

  // Pagination state
  String? _nextUrl;
  bool _hasMore = false;
  bool _isLoadingMore = false;

  bool _isLoading = false;
  String? _error;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  EventProvider({ApiService? apiService, ApiServiceFiltros? filtrosService})
    : _apiService = apiService ?? ApiService(),
      _filtrosService = filtrosService ?? ApiServiceFiltros();

  List<EventModel> get eventsToday => _eventsToday;
  List<EventModel> get eventsWeekly => _eventsWeekly;
  List<EventModel> get mapEvents => _mapEvents;
  List<EventModel> get recommendedEvents => _recommendedEvents;
  bool get isLoadingRecommended => _isLoadingRecommended;
  List<Map<String, dynamic>> get categories => _categories;
  Map<int, List<EventModel>> get eventsByCategory => _eventsByCategory;
  bool get isLoadingCategories => _isLoadingCategories;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;

  // ── Helpers de test (solo en debug / test) ──────────────────────────
  @visibleForTesting
  void setNextUrlForTest(String? url) {
    _nextUrl = url;
    _hasMore = url != null;
  }

  @visibleForTesting
  void addEventsWeeklyForTest(List<EventModel> events) {
    _eventsWeekly
      ..clear()
      ..addAll(events);
  }

  // ── Carga de eventos recomendados (/eventos/feed/) ─────────────────
  Future<void> loadRecommendedEvents() async {
    if (_isLoadingRecommended) return;
    // Skip if data is still fresh (e.g. tab switch without state disposal)
    if (_isFresh(_lastRecommendedAt) && _recommendedEvents.isNotEmpty) return;
    _isLoadingRecommended = true;
    _notify();

    try {
      if (kDebugMode) debugPrint('API REQUEST: GET /eventos/feed/');
      final response = await _apiService.get(
        '/eventos/feed/',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        List<dynamic> eventsJson;

        if (decoded is List) {
          eventsJson = decoded;
        } else if (decoded is Map<String, dynamic> &&
            decoded.containsKey('results')) {
          eventsJson = decoded['results'] as List<dynamic>;
        } else {
          eventsJson = [];
        }

        final events = eventsJson
            .map((j) => EventModel.fromJson(j as Map<String, dynamic>))
            .where((e) => !e.isPrivate)
            .toList();

        for (final e in events) {
          _cache[e.id] = e;
        }

        _recommendedEvents
          ..clear()
          ..addAll(events);

        _lastRecommendedAt = DateTime.now();

        if (kDebugMode) {
          debugPrint(
            'API RESPONSE (feed): ${events.length} recommended events',
          );
        }
      } else {
        if (kDebugMode) {
          debugPrint('API ERROR (feed): status ${response.statusCode}');
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error loading recommended events: $e');
    } finally {
      _isLoadingRecommended = false;
      _notify();
    }
  }

  // ── Carga solo de categorías (ligero, para el mapa) ────────────────
  Future<void> fetchCategories() async {
    if (_isLoadingCategories || _categories.isNotEmpty) return;
    _isLoadingCategories = true;
    _notify();
    try {
      final cats = await _filtrosService.getCategorias();
      _categories
        ..clear()
        ..addAll(_sortCategories(cats));
    } catch (e) {
      if (kDebugMode) debugPrint('Error fetching categories: $e');
    } finally {
      _isLoadingCategories = false;
      _notify();
    }
  }

  // ── Carga de categorías y eventos por categoría ──────────────────────
  Future<void> loadCategoriesAndEvents({
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
  }) async {
    // Skip default (no-filter) load if data is still fresh
    final isDefaultCall =
        ciudad == null &&
        comarca == null &&
        fechaDesde == null &&
        fechaHasta == null &&
        precioMax == null &&
        esGratuito == null;
    if (isDefaultCall &&
        _isFresh(_lastCategoriesAt) &&
        _categories.isNotEmpty) {
      return;
    }
    _isLoadingCategories = true;
    _notify();

    try {
      final cats = await _filtrosService.getCategorias();
      _categories
        ..clear()
        ..addAll(_sortCategories(cats));

      final today = DateTime.now();
      final defaultFechaDesde = DateTime(today.year, today.month, today.day);

      // Load events for each category in parallel
      final futures = cats.map((cat) async {
        final id = cat['id'] as int?;
        if (id == null) return;
        final events = await _filtrosService.getFilteredEvents(
          categorias: [id],
          ciudad: ciudad,
          comarca: comarca,
          fechaDesde: fechaDesde ?? defaultFechaDesde,
          fechaHasta: fechaHasta,
          precioMax: precioMax,
          esGratuito: esGratuito,
        );
        final publicEvents = events.where((e) => !e.isPrivate).toList();
        for (final e in publicEvents) {
          _cache[e.id] = e;
        }
        _eventsByCategory[id] = publicEvents;
      });
      await Future.wait(futures);
      if (isDefaultCall) _lastCategoriesAt = DateTime.now();
    } catch (e) {
      if (kDebugMode) debugPrint('Error loading categories: $e');
    } finally {
      _isLoadingCategories = false;
      _notify();
    }
  }

  // ── Carga inicial de eventos ────────────────────────────────────────
  Future<void> loadEvents({
    List<int>? categorias,
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
    String? search,
  }) async {
    // Skip default (no-filter) load if data is still fresh
    final isDefaultCall =
        categorias == null &&
        ciudad == null &&
        comarca == null &&
        fechaDesde == null &&
        fechaHasta == null &&
        precioMax == null &&
        esGratuito == null &&
        search == null;
    if (isDefaultCall && _isFresh(_lastEventsAt) && _eventsToday.isNotEmpty) {
      return;
    }
    _isLoading = true;
    _error = null;
    _nextUrl = null;
    _hasMore = false;
    _notify();

    try {
      if (kDebugMode) debugPrint('API REQUEST (Home): GET /eventos/');

      final realEvents = await _filtrosService.getFilteredEvents(
        categorias: categorias,
        ciudad: ciudad,
        comarca: comarca,
        fechaDesde: fechaDesde,
        fechaHasta: fechaHasta,
        precioMax: precioMax,
        esGratuito: esGratuito,
        search: search,
      );

      // Actualizar nextUrl y hasMore desde la respuesta paginada
      final paginationInfo = _filtrosService.lastPaginationInfo;
      if (paginationInfo != null) {
        _nextUrl = paginationInfo['next'] as String?;
        _hasMore = _nextUrl != null;
      }

      final publicEvents = realEvents.where((e) => !e.isPrivate).toList();

      if (kDebugMode) {
        debugPrint(
          'API RESPONSE (Home): ${realEvents.length} events, '
          '${publicEvents.length} public.',
        );
      }

      _eventsToday.clear();
      _eventsWeekly.clear();

      for (final event in publicEvents) {
        _cache[event.id] = event;
      }

      if (publicEvents.isNotEmpty) {
        if (publicEvents.length > 3) {
          _eventsToday.addAll(publicEvents.take(3));
          _eventsWeekly.addAll(publicEvents.skip(3));
        } else {
          _eventsToday.addAll(publicEvents);
        }
      }
      if (isDefaultCall) _lastEventsAt = DateTime.now();
    } catch (e) {
      _error = 'Error al cargar los eventos: $e';
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  // ── Cargar más eventos (paginación) ────────────────────────────────
  Future<void> loadMoreEvents() async {
    if (_isLoadingMore || !_hasMore || _nextUrl == null) return;

    _isLoadingMore = true;
    _notify();

    try {
      // Extraer solo el path+query de la URL completa
      final uri = Uri.parse(_nextUrl!);
      final endpoint = uri.path + (uri.query.isNotEmpty ? '?${uri.query}' : '');

      final response = await _apiService.get(endpoint);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        List<dynamic> eventsJson;

        if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
          eventsJson = decoded['results'] as List<dynamic>;
          _nextUrl = decoded['next'] as String?;
          _hasMore = _nextUrl != null;
        } else if (decoded is List) {
          eventsJson = decoded;
          _nextUrl = null;
          _hasMore = false;
        } else {
          eventsJson = [];
          _nextUrl = null;
          _hasMore = false;
        }

        final newEvents = eventsJson
            .map((j) => EventModel.fromJson(j as Map<String, dynamic>))
            .where((e) => !e.isPrivate)
            .toList();
        for (final event in newEvents) {
          _cache[event.id] = event;
        }
        _eventsWeekly.addAll(newEvents);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error loading more events: $e');
    } finally {
      _isLoadingMore = false;
      _notify();
    }
  }

  // ── Eventos del mapa (con caché en memoria) ─────────────────────────
  Future<void> loadMapEvents({
    double? latMin,
    double? latMax,
    double? lonMin,
    double? lonMax,
    List<int>? categorias,
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
    String? search,
  }) async {
    final cacheKey = _buildMapCacheKey(
      latMin,
      latMax,
      lonMin,
      lonMax,
      categorias,
      ciudad,
      comarca,
      fechaDesde,
      fechaHasta,
      precioMax,
      esGratuito,
      search,
    );

    if (_mapCache.containsKey(cacheKey)) {
      final (timestamp, cachedEvents) = _mapCache[cacheKey]!;
      if (DateTime.now().difference(timestamp) < _mapCacheTtl) {
        _mapEvents
          ..clear()
          ..addAll(cachedEvents);
        _notify();
        return;
      }
      _mapCache.remove(cacheKey);
    }

    _isLoading = true;
    _error = null;
    _notify();

    try {
      if (kDebugMode) {
        debugPrint('API REQUEST: GET /eventos/mapa/ [bbox+filtros]');
      }

      final events = await _filtrosService.getMapEvents(
        latMin: latMin,
        latMax: latMax,
        lonMin: lonMin,
        lonMax: lonMax,
        categorias: categorias,
        ciudad: ciudad,
        comarca: comarca,
        fechaDesde: fechaDesde,
        fechaHasta: fechaHasta,
        precioMax: precioMax,
        esGratuito: esGratuito,
        search: search,
      );

      if (kDebugMode) debugPrint('API RESPONSE: ${events.length} map events');

      for (final event in events) {
        _cache[event.id] = event;
      }

      // LRU simple: eliminar la entrada más antigua si el caché está lleno
      if (_mapCache.length >= _mapCacheMaxEntries) {
        final oldestKey = _mapCache.entries
            .reduce((a, b) => a.value.$1.isBefore(b.value.$1) ? a : b)
            .key;
        _mapCache.remove(oldestKey);
      }
      _mapCache[cacheKey] = (DateTime.now(), events);

      _mapEvents
        ..clear()
        ..addAll(events);
    } catch (e) {
      if (kDebugMode) debugPrint('API ERROR (map): $e');
      _error = 'Error al cargar los eventos del mapa';
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<EventModel?> getEventById(String id) async {
    // Consultar caché primero (solo si tiene descripcion completa)
    if (_cache.containsKey(id) && _cache[id]?.description != null) {
      return _cache[id];
    }

    try {
      final response = await _apiService.get('/eventos/$id/');
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final event = EventModel.fromJson(data as Map<String, dynamic>);
        _cache[id] = event;
        return event;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error fetching event $id: $e');
    }
    return null;
  }

  // ── Búsqueda de eventos ─────────────────────────────────────────────
  Future<List<EventModel>> searchEvents(String query) async {
    if (query.isEmpty) return [];
    try {
      final results = await _filtrosService.getFilteredEvents(search: query);
      for (final event in results) {
        _cache[event.id] = event;
      }
      return results;
    } catch (e) {
      return [];
    }
  }

  // ── Limpiar caché (ej. al hacer logout) ───────────────────────────
  void clearCache() {
    _cache.clear();
    _mapCache.clear();
    _lastRecommendedAt = null;
    _lastCategoriesAt = null;
    _lastEventsAt = null;
  }

  // ── Helpers privados ──────────────────────────────────────────

  /// Ordena categorías poniendo 'altres'/'otros' al final.
  List<Map<String, dynamic>> _sortCategories(List<Map<String, dynamic>> cats) {
    final regular = <Map<String, dynamic>>[];
    final altres = <Map<String, dynamic>>[];
    for (final cat in cats) {
      final name = (cat['nombre']?.toString() ?? cat['name']?.toString() ?? '')
          .toLowerCase();
      if (name == 'altres' || name == 'otros') {
        altres.add(cat);
      } else {
        regular.add(cat);
      }
    }
    return [...regular, ...altres];
  }

  String _buildMapCacheKey(
    double? latMin,
    double? latMax,
    double? lonMin,
    double? lonMax,
    List<int>? categorias,
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
    String? search,
  ) {
    String base = '';
    if (latMin == null || latMax == null || lonMin == null || lonMax == null) {
      base = 'map_no_bbox';
    } else {
      // Redondear a 4 decimales (precisión ~11m) para mayor granularidad al hacer zoom
      final lat1 = latMin.toStringAsFixed(4);
      final lat2 = latMax.toStringAsFixed(4);
      final lon1 = lonMin.toStringAsFixed(4);
      final lon2 = lonMax.toStringAsFixed(4);
      base = 'map_${lat1}_${lat2}_${lon1}_$lon2';
    }

    if (categorias != null && categorias.isNotEmpty)
      base += '_cat${categorias.join(',')}';
    if (ciudad != null) base += '_c$ciudad';
    if (comarca != null) base += '_com$comarca';
    if (fechaDesde != null) base += '_fd${fechaDesde.toIso8601String()}';
    if (fechaHasta != null) base += '_fh${fechaHasta.toIso8601String()}';
    if (precioMax != null) base += '_p$precioMax';
    if (esGratuito != null) base += '_g$esGratuito';
    if (search != null) base += '_s$search';

    return base;
  }
}
