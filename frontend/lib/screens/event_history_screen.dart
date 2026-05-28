import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/historial_events_service.dart';
import '../utils/constants.dart';

/// All 42 comarques of Catalonia — used for the comarca filter picker.
const _kComarcaNames = [
  "Val d'Aran",
  'Pallars Sobirà',
  'Alta Ribagorça',
  'Cerdanya',
  'Alt Urgell',
  'Alt Empordà',
  'Garrotxa',
  'Pallars Jussà',
  'Solsonès',
  'Berguedà',
  "Pla de l'Estany",
  'Noguera',
  'Osona',
  'Selva',
  'Baix Empordà',
  'Gironès',
  'Segarra',
  'Vallès Oriental',
  'Segrià',
  'Bages',
  'Urgell',
  'Vallès Occidental',
  'Anoia',
  'Alt Penedès',
  'Alt Camp',
  'Baix Penedès',
  'Baix Camp',
  'Ripollès',
  "Pla d'Urgell",
  'Maresme',
  'Baix Llobregat',
  'Garrigues',
  'Conca de Barberà',
  'Barcelonès',
  'Priorat',
  "Ribera d'Ebre",
  'Garraf',
  'Terra Alta',
  'Tarragonès',
  'Baix Ebre',
  'Montsià',
];

class EventHistoryScreen extends StatefulWidget {
  /// When provided the comarca filter is pre-selected (e.g. coming from the map).
  final String? comarcaFilter;
  final HistorialEventsService? serviceOverride;

  const EventHistoryScreen({
    super.key,
    this.comarcaFilter,
    this.serviceOverride,
  });

  @override
  State<EventHistoryScreen> createState() => _EventHistoryScreenState();
}

class _EventHistoryScreenState extends State<EventHistoryScreen> {
  late final HistorialEventsService _service;
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  List<HistorialEventoModel> _events = const [];
  int _page = 0;
  bool _hasMore = true;

  String? _selectedComarca;

  @override
  void initState() {
    super.initState();
    _service = widget.serviceOverride ?? HistorialEventsService();
    _selectedComarca = widget.comarcaFilter;
    _scrollController.addListener(_onScroll);
    _loadHistorial();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadHistorial() async {
    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _error = null;
      _events = const [];
      _page = 0;
      _hasMore = true;
    });
    await _loadMore();
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);

    try {
      final result = await _service.getHistorialPage(
        page: _page + 1,
        comarca: _selectedComarca,
      );
      if (!mounted) return;
      setState(() {
        _events = [..._events, ...result.events];
        _page += 1;
        _hasMore = result.hasNext;
      });
    } catch (e) {
      if (!mounted) return;
      if (_page == 0) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _applyComarcaFilter(String? comarca) {
    if (_selectedComarca == comarca) return;
    setState(() => _selectedComarca = comarca);
    _loadHistorial();
  }

  void _showComarcaPickerSheet(AppLocalizations l10n) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 4),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Text(
                    l10n.filtrarPerComarca,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Divider(height: 1, color: Colors.grey.shade200),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: _kComarcaNames.length + 1,
                    itemBuilder: (_, i) {
                      if (i == 0) {
                        final isAll = _selectedComarca == null;
                        return ListTile(
                          leading: Icon(
                            Icons.public_rounded,
                            color: isAll
                                ? AppColors.primary
                                : Colors.grey.shade500,
                          ),
                          title: Text(
                            l10n.totesLesComarques,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: isAll
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                              color: isAll ? AppColors.primary : Colors.black87,
                            ),
                          ),
                          trailing: isAll
                              ? Icon(
                                  Icons.check_rounded,
                                  color: AppColors.primary,
                                  size: 18,
                                )
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            _applyComarcaFilter(null);
                          },
                        );
                      }
                      final name = _kComarcaNames[i - 1];
                      final isSelected = name == _selectedComarca;
                      return ListTile(
                        leading: Icon(
                          Icons.location_on_outlined,
                          color: isSelected
                              ? AppColors.primary
                              : Colors.grey.shade500,
                        ),
                        title: Text(
                          name,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.normal,
                            color: isSelected
                                ? AppColors.primary
                                : Colors.black87,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_rounded,
                                color: AppColors.primary,
                                size: 18,
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          _applyComarcaFilter(name);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: Colors.black87,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          l10n.historialDEsdeveniments,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: Colors.black87,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
      ),
      body: Column(
        children: [
          _ComarcaFilterChip(
            selected: _selectedComarca,
            l10n: l10n,
            onTap: () => _showComarcaPickerSheet(l10n),
            onClear: () => _applyComarcaFilter(null),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadHistorial,
              color: AppColors.primary,
              child: _buildBody(l10n),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    size: 52,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _loadHistorial,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(
                      l10n.reintenta,
                      style: const TextStyle(fontFamily: 'Outfit'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (_events.isEmpty) {
      final emptyText = _selectedComarca != null
          ? l10n.noHistorialComarca(_selectedComarca!)
          : l10n.encaraNoTensHistorial;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 64,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    emptyText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      itemCount: _events.length + (_hasMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (_, i) {
        if (i == _events.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        return _EventHistoryCard(event: _events[i]);
      },
    );
  }
}

// ─── Filter chip ───────────────────────────────────────────────────────────────

class _ComarcaFilterChip extends StatelessWidget {
  final String? selected;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _ComarcaFilterChip({
    required this.selected,
    required this.l10n,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = selected != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Colors.white,
      child: Row(
        children: [
          GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive
                      ? AppColors.primary.withValues(alpha: 0.5)
                      : Colors.grey.shade300,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: isActive ? AppColors.primary : Colors.grey.shade600,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    selected ?? l10n.filtrarPerComarca,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13,
                      color: isActive
                          ? AppColors.primary
                          : Colors.grey.shade700,
                      fontWeight: isActive
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  if (!isActive) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: Colors.grey.shade600,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isActive) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onClear,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Event Card ────────────────────────────────────────────────────────────────

class _EventHistoryCard extends StatelessWidget {
  final HistorialEventoModel event;

  const _EventHistoryCard({required this.event});

  String _formatDate(DateTime? date, String locale) {
    if (date == null) return '-';
    return DateFormat('d MMM y', locale).format(date);
  }

  bool _isVirtual(String? modalidad) {
    final normalized = (modalidad ?? '').toLowerCase();
    return normalized.contains('virtual') ||
        normalized.contains('no presencial') ||
        normalized.contains('en linea') ||
        normalized.contains('en línia') ||
        normalized.contains('online') ||
        normalized.contains('digital');
  }

  bool _hasWildcardDate(DateTime? fechaInicio, DateTime? fechaFin) {
    return (fechaInicio?.year == 9999) || (fechaFin?.year == 9999);
  }

  String _dateRangeOrLabel(String locale) {
    final hideDates =
        event.ocultarFechas ||
        event.esPermanente ||
        _hasWildcardDate(event.fechaInicio, event.fechaFin);

    if (hideDates) {
      return _isVirtual(event.modalidad) ? 'Actividad Virtual' : 'Permanent';
    }

    if (event.fechaFin != null && event.fechaFin != event.fechaInicio) {
      return '${_formatDate(event.fechaInicio, locale)} – ${_formatDate(event.fechaFin, locale)}';
    }
    return _formatDate(event.fechaInicio, locale);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final hasImage = event.imagenUrl != null && event.imagenUrl!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Image / placeholder ─────────────────────────────
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              bottomLeft: Radius.circular(16),
            ),
            child: SizedBox(
              width: 90,
              height: 110,
              child: hasImage
                  ? Image.network(
                      event.imagenUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imageFallback(),
                    )
                  : _imageFallback(),
            ),
          ),

          // ── Content ─────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category badge
                  if (event.categoria != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        event.categoria!,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  if (event.categoria != null) const SizedBox(height: 6),

                  // Title
                  Text(
                    event.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Date range
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _dateRangeOrLabel(locale),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  // Location
                  if (event.ciudad != null && event.ciudad!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.ciudad!,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 8),

                  // Finished badge
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 11,
                              color: Colors.grey.shade500,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              l10n.finalitzat,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11,
                                color: Colors.grey.shade500,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.08),
      child: const Center(
        child: Icon(Icons.event_rounded, size: 32, color: AppColors.primary),
      ),
    );
  }
}
