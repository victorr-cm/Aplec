import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/event_service.dart';
import '../services/proximos_events_service.dart';
import '../utils/constants.dart';

class ProximosEventsScreen extends StatefulWidget {
  final ProximosEventsService? service;

  const ProximosEventsScreen({super.key, this.service});

  @override
  State<ProximosEventsScreen> createState() => _ProximosEventsScreenState();
}

class _ProximosEventsScreenState extends State<ProximosEventsScreen> {
  late final ProximosEventsService _service =
      widget.service ?? ProximosEventsService();

  bool _isLoading = true;
  String? _error;
  List<ProximoEventoModel> _events = const [];

  @override
  void initState() {
    super.initState();
    _loadProximos();
  }

  Future<void> _loadProximos() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final events = await _service.getProximos();
      if (!mounted) return;
      setState(() => _events = events);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          AppLocalizations.of(context)!.proximsEsdeveniments,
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
      body: RefreshIndicator(
        onRefresh: _loadProximos,
        color: AppColors.primary,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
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
                    onPressed: _loadProximos,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(
                      AppLocalizations.of(context)!.reintenta,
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
                    Icons.calendar_today_outlined,
                    size: 64,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context)!.noTensEsdevenimentsProxims,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.registraTePerVeureLsAqui,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13,
                      color: Colors.grey.shade400,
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
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      itemCount: _events.length,
      separatorBuilder: (context, i) => const SizedBox(height: 14),
      itemBuilder: (context, index) => _ProximoEventoCard(
        event: _events[index],
        onUnregistered: () {
          setState(() {
            _events = List.from(_events)..removeAt(index);
          });
        },
      ),
    );
  }
}

// ─── Event Card ────────────────────────────────────────────────────────────────

class _ProximoEventoCard extends StatefulWidget {
  final ProximoEventoModel event;
  final VoidCallback onUnregistered;

  const _ProximoEventoCard({required this.event, required this.onUnregistered});

  @override
  State<_ProximoEventoCard> createState() => _ProximoEventoCardState();
}

class _ProximoEventoCardState extends State<_ProximoEventoCard> {
  bool _isUnregistering = false;
  final EventService _eventService = EventService();

  Future<void> _showUnregisterDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          l10n.cancelarInscripcio,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          l10n.cancelarInscripcioMissatge,
          style: const TextStyle(fontFamily: 'Outfit'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              l10n.cancelar,
              style: const TextStyle(fontFamily: 'Outfit'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(
              l10n.confirmar,
              style: const TextStyle(fontFamily: 'Outfit'),
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() => _isUnregistering = true);

    final result = await _eventService.unregisterAttendance(
      widget.event.eventoId,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      widget.onUnregistered();
    } else {
      setState(() => _isUnregistering = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                AppLocalizations.of(context)!.errorCancellarInscripcio,
            style: const TextStyle(fontFamily: 'Outfit'),
          ),
        ),
      );
    }
  }

  void _showQrDialog(BuildContext context, String tokenQr, String titulo) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          titulo,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.mostrarEntrada,
              style: TextStyle(
                fontFamily: 'Outfit',
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: QrImageView(data: tokenQr, version: QrVersions.auto, size: 250),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancelar),
          ),
        ],
      ),
    );
  }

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
        widget.event.ocultarFechas ||
        widget.event.esPermanente ||
        _hasWildcardDate(widget.event.fechaInicio, widget.event.fechaFin);

    if (hideDates) {
      return _isVirtual(widget.event.modalidad)
          ? 'Actividad Virtual'
          : 'Permanent';
    }

    if (widget.event.fechaFin != null &&
        widget.event.fechaFin != widget.event.fechaInicio) {
      return '${_formatDate(widget.event.fechaInicio, locale)} – ${_formatDate(widget.event.fechaFin, locale)}';
    }
    return _formatDate(widget.event.fechaInicio, locale);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final hasImage =
        widget.event.imagenUrl != null && widget.event.imagenUrl!.isNotEmpty;

    return Stack(
      children: [
        Container(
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
                          widget.event.imagenUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, _) => _imageFallback(),
                        )
                      : _imageFallback(),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.event.categoria != null)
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
                            widget.event.categoria!,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      if (widget.event.categoria != null)
                        const SizedBox(height: 6),
                      Text(
                        widget.event.titulo,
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
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 12,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _dateRangeOrLabel(locale),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (widget.event.ciudad != null &&
                          widget.event.ciudad!.isNotEmpty) ...[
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
                                widget.event.ciudad!,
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.event_available_rounded,
                                  size: 11,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  l10n.registratBadge,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.event.esPrivado &&
                              widget.event.tokenQr != null)
                            widget.event.tokenQrUsat
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 13,
                                          color: Colors.green,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          l10n.entradaValidada,
                                          style: const TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 11,
                                            color: Colors.green,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : GestureDetector(
                                    onTap: () => _showQrDialog(
                                      context,
                                      widget.event.tokenQr!,
                                      widget.event.titulo,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondary.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.qr_code_2_rounded,
                                            size: 13,
                                            color: AppColors.secondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            l10n.mostrarEntrada,
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 11,
                                              color: AppColors.secondary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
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
        ),
        Positioned(
          top: 2,
          right: 2,
          child: _isUnregistering
              ? const SizedBox(
                  width: 32,
                  height: 32,
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                )
              : PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.more_vert,
                    size: 18,
                    color: Colors.grey.shade400,
                  ),
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'unregister',
                      child: Text(
                        l10n.cancelarInscripcio,
                        style: const TextStyle(fontFamily: 'Outfit'),
                      ),
                    ),
                  ],
                  onSelected: (_) => _showUnregisterDialog(),
                ),
        ),
      ],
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
