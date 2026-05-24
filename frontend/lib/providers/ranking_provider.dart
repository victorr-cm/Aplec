import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../album/ranking_model.dart';
import '../services/ranking_service.dart';

// ──────────────────────────────────────────────────────────────────────────────
// Private value object: state for one ranking sub-tab
// ──────────────────────────────────────────────────────────────────────────────

class RankingTabState {
  final List<RankingEntry> entries;
  final RankingEntry? userRanking;
  final int totalCount;
  final bool hasMore;
  final int currentPage;
  final bool isLoading;
  final String? error;

  const RankingTabState({
    required this.entries,
    this.userRanking,
    required this.totalCount,
    required this.hasMore,
    required this.currentPage,
    required this.isLoading,
    this.error,
  });

  /// Creates an empty/initial state.
  const RankingTabState.empty()
    : entries = const [],
      userRanking = null,
      totalCount = 0,
      hasMore = false,
      currentPage = 0,
      isLoading = false,
      error = null;

  RankingTabState copyWith({
    List<RankingEntry>? entries,
    Object? userRanking = _sentinel,
    int? totalCount,
    bool? hasMore,
    int? currentPage,
    bool? isLoading,
    Object? error = _sentinel,
  }) {
    return RankingTabState(
      entries: entries ?? this.entries,
      userRanking: userRanking == _sentinel
          ? this.userRanking
          : userRanking as RankingEntry?,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      isLoading: isLoading ?? this.isLoading,
      error: error == _sentinel ? this.error : error as String?,
    );
  }
}

// Sentinel value used in copyWith to distinguish null from "not provided".
const Object _sentinel = Object();

// ──────────────────────────────────────────────────────────────────────────────
// RankingProvider
// ──────────────────────────────────────────────────────────────────────────────

/// Provider that manages ranking state for the three sub-tabs
/// (Global, Categoria, Comarca) in [RankingsTab].
///
/// Follows the same [ChangeNotifier] + constructor-injection pattern as
/// [BadgeProvider] and [EventProvider].
class RankingProvider extends ChangeNotifier {
  final RankingService _rankingService;

  RankingProvider({RankingService? rankingService})
    : _rankingService = rankingService ?? RankingService();

  // ── Sub-tab state ─────────────────────────────────────────────────────

  RankingTabState _globalState = const RankingTabState.empty();
  RankingTabState _comarcaState = const RankingTabState.empty();
  RankingTabState _categoriaState = const RankingTabState.empty();

  // ── Filter state ──────────────────────────────────────────────────────

  RankingOptions? _options;
  String? _selectedComarca;
  int? _selectedCategoriaId;

  // ── Getters ───────────────────────────────────────────────────────────

  RankingTabState get globalState => _globalState;
  RankingTabState get comarcaState => _comarcaState;
  RankingTabState get categoriaState => _categoriaState;

  RankingOptions? get options => _options;
  String? get selectedComarca => _selectedComarca;
  int? get selectedCategoriaId => _selectedCategoriaId;

  /// True once the global ranking has been successfully loaded at least once.
  bool get hasGlobalData => _globalState.entries.isNotEmpty;

  /// True once the comarca ranking has been successfully loaded at least once.
  bool get hasComarcaData => _comarcaState.entries.isNotEmpty;

  /// True once the categoria ranking has been successfully loaded at least once.
  bool get hasCategoriaData => _categoriaState.entries.isNotEmpty;

  // ── Global ────────────────────────────────────────────────────────────

  /// Initial load of the global ranking (page 1, clears previous data).
  Future<void> loadGlobal() async {
    _globalState = _globalState.copyWith(isLoading: true, error: null);
    notifyListeners();

    try {
      final page = await _rankingService.fetchGlobal(page: 1);
      if (page != null) {
        _globalState = RankingTabState(
          entries: page.entries,
          userRanking: page.userRanking,
          totalCount: page.totalCount,
          hasMore: page.hasMore,
          currentPage: 1,
          isLoading: false,
          error: null,
        );
      } else {
        _globalState = _globalState.copyWith(
          isLoading: false,
          error: 'No s\'ha pogut carregar el rànquing global.',
        );
      }
    } on SocketException {
      _globalState = _globalState.copyWith(
        isLoading: false,
        error: 'Sense connexió a internet.',
      );
    } on TimeoutException {
      _globalState = _globalState.copyWith(
        isLoading: false,
        error: 'El servidor no respon. Intenta-ho més tard.',
      );
    } catch (e) {
      _globalState = _globalState.copyWith(
        isLoading: false,
        error: 'Error inesperat en carregar el rànquing.',
      );
      if (kDebugMode) debugPrint('RankingProvider.loadGlobal: $e');
    }

    notifyListeners();
  }

  /// Appends the next page of global entries.
  Future<void> loadMoreGlobal() async {
    if (!_globalState.hasMore || _globalState.isLoading) return;

    final nextPage = _globalState.currentPage + 1;
    _globalState = _globalState.copyWith(isLoading: true);
    notifyListeners();

    try {
      final page = await _rankingService.fetchGlobal(page: nextPage);
      if (page != null) {
        _globalState = RankingTabState(
          entries: [..._globalState.entries, ...page.entries],
          userRanking: page.userRanking ?? _globalState.userRanking,
          totalCount: page.totalCount,
          hasMore: page.hasMore,
          currentPage: nextPage,
          isLoading: false,
          error: null,
        );
      } else {
        _globalState = _globalState.copyWith(isLoading: false);
      }
    } catch (e) {
      _globalState = _globalState.copyWith(isLoading: false);
      if (kDebugMode) debugPrint('RankingProvider.loadMoreGlobal: $e');
    }

    notifyListeners();
  }

  /// Resets and reloads the global ranking from page 1.
  Future<void> refreshGlobal() async {
    _globalState = const RankingTabState.empty();
    await loadGlobal();
  }

  // ── Comarca ───────────────────────────────────────────────────────────

  /// Initial load of the comarca ranking for [_selectedComarca].
  Future<void> loadComarca() async {
    final comarca = _selectedComarca;
    if (comarca == null) return;

    _comarcaState = _comarcaState.copyWith(isLoading: true, error: null);
    notifyListeners();

    try {
      final page = await _rankingService.fetchByComarca(
        comarca: comarca,
        page: 1,
      );
      if (page != null) {
        _comarcaState = RankingTabState(
          entries: page.entries,
          userRanking: page.userRanking,
          totalCount: page.totalCount,
          hasMore: page.hasMore,
          currentPage: 1,
          isLoading: false,
          error: null,
        );
      } else {
        _comarcaState = _comarcaState.copyWith(
          isLoading: false,
          error: 'No s\'ha pogut carregar el rànquing de comarca.',
        );
      }
    } on SocketException {
      _comarcaState = _comarcaState.copyWith(
        isLoading: false,
        error: 'Sense connexió a internet.',
      );
    } catch (e) {
      _comarcaState = _comarcaState.copyWith(isLoading: false);
      if (kDebugMode) debugPrint('RankingProvider.loadComarca: $e');
    }

    notifyListeners();
  }

  Future<void> loadMoreComarca() async {
    final comarca = _selectedComarca;
    if (comarca == null || !_comarcaState.hasMore || _comarcaState.isLoading)
      return;

    final nextPage = _comarcaState.currentPage + 1;
    _comarcaState = _comarcaState.copyWith(isLoading: true);
    notifyListeners();

    try {
      final page = await _rankingService.fetchByComarca(
        comarca: comarca,
        page: nextPage,
      );
      if (page != null) {
        _comarcaState = RankingTabState(
          entries: [..._comarcaState.entries, ...page.entries],
          userRanking: page.userRanking ?? _comarcaState.userRanking,
          totalCount: page.totalCount,
          hasMore: page.hasMore,
          currentPage: nextPage,
          isLoading: false,
          error: null,
        );
      } else {
        _comarcaState = _comarcaState.copyWith(isLoading: false);
      }
    } catch (e) {
      _comarcaState = _comarcaState.copyWith(isLoading: false);
      if (kDebugMode) debugPrint('RankingProvider.loadMoreComarca: $e');
    }

    notifyListeners();
  }

  Future<void> refreshComarca() async {
    _comarcaState = const RankingTabState.empty();
    await loadComarca();
  }

  // ── Categoria ─────────────────────────────────────────────────────────

  /// Initial load of the categoria ranking for [_selectedCategoriaId].
  Future<void> loadCategoria() async {
    final categoriaId = _selectedCategoriaId;
    if (categoriaId == null) return;

    _categoriaState = _categoriaState.copyWith(isLoading: true, error: null);
    notifyListeners();

    try {
      final page = await _rankingService.fetchByCategoria(
        categoriaId: categoriaId,
        page: 1,
      );
      if (page != null) {
        _categoriaState = RankingTabState(
          entries: page.entries,
          userRanking: page.userRanking,
          totalCount: page.totalCount,
          hasMore: page.hasMore,
          currentPage: 1,
          isLoading: false,
          error: null,
        );
      } else {
        _categoriaState = _categoriaState.copyWith(
          isLoading: false,
          error: 'No s\'ha pogut carregar el rànquing de categoria.',
        );
      }
    } on SocketException {
      _categoriaState = _categoriaState.copyWith(
        isLoading: false,
        error: 'Sense connexió a internet.',
      );
    } catch (e) {
      _categoriaState = _categoriaState.copyWith(isLoading: false);
      if (kDebugMode) debugPrint('RankingProvider.loadCategoria: $e');
    }

    notifyListeners();
  }

  Future<void> loadMoreCategoria() async {
    final categoriaId = _selectedCategoriaId;
    if (categoriaId == null ||
        !_categoriaState.hasMore ||
        _categoriaState.isLoading) {
      return;
    }

    final nextPage = _categoriaState.currentPage + 1;
    _categoriaState = _categoriaState.copyWith(isLoading: true);
    notifyListeners();

    try {
      final page = await _rankingService.fetchByCategoria(
        categoriaId: categoriaId,
        page: nextPage,
      );
      if (page != null) {
        _categoriaState = RankingTabState(
          entries: [..._categoriaState.entries, ...page.entries],
          userRanking: page.userRanking ?? _categoriaState.userRanking,
          totalCount: page.totalCount,
          hasMore: page.hasMore,
          currentPage: nextPage,
          isLoading: false,
          error: null,
        );
      } else {
        _categoriaState = _categoriaState.copyWith(isLoading: false);
      }
    } catch (e) {
      _categoriaState = _categoriaState.copyWith(isLoading: false);
      if (kDebugMode) debugPrint('RankingProvider.loadMoreCategoria: $e');
    }

    notifyListeners();
  }

  Future<void> refreshCategoria() async {
    _categoriaState = const RankingTabState.empty();
    await loadCategoria();
  }

  // ── Filter setters ────────────────────────────────────────────────────

  /// Updates the selected comarca and triggers a comarca refresh.
  Future<void> setSelectedComarca(String comarca) async {
    _selectedComarca = comarca;
    _comarcaState = const RankingTabState.empty();
    await loadComarca();
  }

  /// Updates the selected categoria and triggers a categoria refresh.
  Future<void> setSelectedCategoria(int categoriaId) async {
    _selectedCategoriaId = categoriaId;
    _categoriaState = const RankingTabState.empty();
    await loadCategoria();
  }

  // ── Options ───────────────────────────────────────────────────────────

  /// Fetches the available comarcas and categories for filter selectors.
  Future<void> loadOptions() async {
    try {
      final opts = await _rankingService.fetchOptions();
      if (opts != null) {
        _options = opts;
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('RankingProvider.loadOptions: $e');
    }
  }
}
