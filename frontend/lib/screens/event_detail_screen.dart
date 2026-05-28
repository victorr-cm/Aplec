import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../gen_l10n/app_localizations.dart';
import '../models/event_model.dart';
import '../utils/constants.dart';
import '../services/event_service.dart';
import 'package:provider/provider.dart';
import '../providers/event_provider.dart';
import '../providers/saved_events_provider.dart';
import '../providers/badge_provider.dart';
import '../providers/ranking_provider.dart';
import '../providers/historial_events_provider.dart';

import 'chat_screen.dart';
import 'my_entrades_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class EventDetailScreen extends StatefulWidget {
  final EventModel event;
  final bool isPrivate;
  final bool isAttending;
  final String? tokenQr;
  final bool tokenQrUsat;

  final EventService? eventService;

  const EventDetailScreen({
    super.key,
    required this.event,
    this.isPrivate = false,
    this.isAttending = false,
    this.tokenQr,
    this.tokenQrUsat = false,
    this.eventService,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late EventService _eventService;
  bool _isLoading = false;

  bool _isAttendLoading = false;
  bool _isAttending = false;
  bool _isCheckInDone = false;
  bool _isCheckInLoading = false;
  EventModel? _detailedEvent;

  bool _isSaved = false;
  bool _isSaveLoading = false;

  bool _isVirtual(String? modalidad) {
    final normalized = (modalidad ?? '').toLowerCase();
    return normalized.contains('virtual') ||
        normalized.contains('no presencial') ||
        normalized.contains('en linea') ||
        normalized.contains('en línia') ||
        normalized.contains('online') ||
        normalized.contains('digital');
  }

  bool _hasWildcardDate(EventModel event) {
    final start = DateTime.tryParse(event.date);
    final end = DateTime.tryParse(event.endDate ?? '');
    return (start?.year == 9999) || (end?.year == 9999);
  }

  /// Returns true if today falls within the check-in window for [event].
  /// Mirrors the backend's _validate_event_time_window() logic: ±1 day margin.
  bool _isWithinCheckInWindow(EventModel event) {
    if (event.isPermanent || _hasWildcardDate(event)) return true;

    final now = DateTime.now();
    const margin = Duration(days: 1);

    final start = DateTime.tryParse(event.date);
    final end = event.endDate != null
        ? DateTime.tryParse(event.endDate!)
        : null;

    if (start == null) return true; // unparseable → let backend decide

    if (now.isBefore(start.subtract(margin))) return false; // too early
    if (end != null && now.isAfter(end.add(margin))) return false; // too late
    if (end == null && now.isAfter(start.add(margin)))
      return false; // single-day, too late

    return true;
  }

  String _eventDateLabel(EventModel event) {
    final hideDates =
        event.hideDates || event.isPermanent || _hasWildcardDate(event);
    if (!hideDates) return event.date;
    return _isVirtual(event.modality) ? 'Actividad Virtual' : 'Permanent';
  }

  @override
  void initState() {
    super.initState();
    _eventService = widget.eventService ?? EventService();
    _isAttending = widget.isAttending;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetchDetails();
    });
  }

  Future<void> _fetchDetails() async {
    final savedProvider = Provider.of<SavedEventsProvider>(
      context,
      listen: false,
    );
    await savedProvider.ensureLoaded();
    if (mounted) {
      setState(() {
        _isSaved = savedProvider.isSaved(widget.event.id);
      });
    }

    final provider = Provider.of<EventProvider>(context, listen: false);
    final eventId = int.tryParse(widget.event.id);
    if (eventId != null) {
      final attending = await _eventService.isAttending(eventId);
      if (mounted) {
        setState(() {
          _isAttending = attending || widget.isAttending;
        });
      }
      // For public events, also check if GPS check-in has been completed
      if (!widget.isPrivate && (attending || widget.isAttending)) {
        final status = await _eventService.getAttendanceStatus(eventId);
        if (mounted) {
          setState(() {
            _isCheckInDone = status == 'completada';
          });
        }
      }
    }
    final evt = await provider.getEventById(widget.event.id);
    if (mounted && evt != null) {
      setState(() {
        _detailedEvent = evt;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final eventToShow = _detailedEvent ?? widget.event;
    final locationGeo = (eventToShow.comarca?.isNotEmpty == true)
        ? eventToShow.comarca!
        : eventToShow.location;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            actions: [
              _isSaveLoading
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      ),
                    )
                  : IconButton(
                      icon: Icon(
                        _isSaved ? Icons.bookmark : Icons.bookmark_border,
                        color: Colors.white,
                      ),
                      tooltip: _isSaved
                          ? l10n.desguardarEsdeveniment
                          : l10n.guardarEsdeveniment,
                      onPressed: _handleSaveToggle,
                    ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.event.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: widget.event.imageUrl.isNotEmpty
                        ? widget.event.imageUrl
                        : 'https://via.placeholder.com/400x300',
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey[300],
                      child: const Center(
                        child: Icon(
                          Icons.image_not_supported,
                          size: 48,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (eventToShow.subtitle != null &&
                        eventToShow.subtitle!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: Text(
                          eventToShow.subtitle!,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black54,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    _buildInfoRow(
                      Icons.calendar_today,
                      l10n.dataInici,
                      _eventDateLabel(eventToShow),
                    ),
                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.location_on,
                      l10n.ubicacioLabel,
                      [
                        if (eventToShow.address != null &&
                            eventToShow.address!.isNotEmpty)
                          eventToShow.address!,
                        if (locationGeo.isNotEmpty) locationGeo,
                      ].join(', '),
                    ),
                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.category,
                      l10n.categoriaLabel,
                      eventToShow.category,
                    ),
                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.euro,
                      l10n.preuLabel,
                      eventToShow.isFree
                          ? l10n.gratuit
                          : eventToShow.price > 0
                          ? '${eventToShow.price}€'
                          : l10n.gratuit,
                    ),

                    if (eventToShow.description != null &&
                        eventToShow.description!.isNotEmpty) ...[
                      const SizedBox(height: 25),
                      Text(
                        l10n.informacioEvent,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Outfit',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        eventToShow.description!,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                    const SizedBox(height: 30),
                    if (widget.isPrivate && widget.tokenQr != null)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => showEntradaBottomSheet(
                            context,
                            tokenQr: widget.tokenQr!,
                            titulo: eventToShow.title,
                            tokenQrUsat: widget.tokenQrUsat,
                          ),
                          icon: const Icon(
                            Icons.qr_code_2_rounded,
                            color: Colors.white,
                          ),
                          label: Text(
                            l10n.veureLaEntrada,
                            style: const TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading
                              ? null
                              : () => _handleButtonPress(l10n),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  widget.isPrivate
                                      ? l10n.solicitarUnirse
                                      : (eventToShow.ticketButtonLabel !=
                                                    null &&
                                                eventToShow
                                                    .ticketButtonLabel!
                                                    .isNotEmpty
                                            ? eventToShow.ticketButtonLabel!
                                            : l10n.reservarEntrades),
                                  style: const TextStyle(color: Colors.white),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                ),
                        ),
                      ),
                    if (!widget.isPrivate) ...[
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        child: _isAttending
                            ? ElevatedButton.icon(
                                onPressed: _isAttendLoading
                                    ? null
                                    : () => _handleCancelAttendance(l10n),
                                icon: _isAttendLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.cancel_outlined,
                                        color: Colors.white,
                                      ),
                                label: Text(
                                  l10n.cancelarInscripcio,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red.shade600,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              )
                            : ElevatedButton.icon(
                                onPressed: (_isAttendLoading || _isAttending)
                                    ? null
                                    : () => _handleAttendance(l10n),
                                icon: _isAttendLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      )
                                    : Icon(
                                        _isAttending
                                            ? Icons.check_circle
                                            : Icons
                                                  .check_circle_outline_rounded,
                                        color: Colors.white,
                                      ),
                                label: Text(
                                  _isAttending
                                      ? l10n.yaAsistiras
                                      : l10n.assistire,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  disabledBackgroundColor: _isAttending
                                      ? Colors.green[600]
                                      : null,
                                  disabledForegroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                      ),
                      // ── GPS check-in section (public events only) ──────────
                      if (_isAttending &&
                          !_isCheckInDone &&
                          _isWithinCheckInWindow(eventToShow)) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primary.withOpacity(0.25),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.bannerValidaAssistencia,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isCheckInLoading
                                ? null
                                : _handleCheckIn,
                            icon: _isCheckInLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.location_on_rounded,
                                    color: Colors.white,
                                  ),
                            label: Text(
                              l10n.validaAssistencia,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_isAttending && _isCheckInDone) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: Colors.green.shade600,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.assistenciaJaValidada,
                                style: TextStyle(
                                  color: Colors.green.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                eventoId: int.parse(widget.event.id),
                                eventoTitulo: widget.event.title,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.chat_bubble_outline,
                          color: AppColors.primary,
                        ),
                        label: Text(
                          l10n.chatDelEsdeveniment,
                          style: const TextStyle(color: AppColors.primary),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCheckIn() async {
    if (_isCheckInLoading) return;
    final l10n = AppLocalizations.of(context)!;

    setState(() => _isCheckInLoading = true);
    try {
      // 1. Check / request location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.errorUbicacioPermis),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.errorUbicacioPermisDefinitiu),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // 2. Get current GPS position (15 s timeout)
      late Position position;
      try {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        ).timeout(const Duration(seconds: 15));
      } on TimeoutException {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.errorUbicacioTimeout),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // 3. Call backend check-in endpoint
      final eventId = int.parse(widget.event.id);
      final result = await _eventService.confirmAttendanceGPS(
        eventId: eventId,
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() => _isCheckInDone = true);
        final alreadyConfirmed = result['already_confirmed'] == true;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              alreadyConfirmed
                  ? l10n.assistenciaJaValidada
                  : l10n.assistenciaConfirmada,
            ),
            backgroundColor: Colors.green,
          ),
        );
        if (!alreadyConfirmed) {
          context.read<BadgeProvider>().refreshAll();
          context.read<RankingProvider>().refreshGlobal();
          context.read<HistorialEventsProvider>().refresh();
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']?.toString() ?? ''),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckInLoading = false);
      }
    }
  }

  Future<void> _handleSaveToggle() async {
    if (_isSaveLoading) return;
    final savedProvider = Provider.of<SavedEventsProvider>(
      context,
      listen: false,
    );
    setState(() => _isSaveLoading = true);
    if (_isSaved) {
      await savedProvider.removeSavedEvent(widget.event.id);
    } else {
      await savedProvider.saveEvent(widget.event.id);
    }
    if (mounted) {
      setState(() {
        _isSaved = savedProvider.isSaved(widget.event.id);
        _isSaveLoading = false;
      });
      if (savedProvider.error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(savedProvider.error!)));
      }
    }
  }

  Future<void> _handleButtonPress(AppLocalizations l10n) async {
    final eventToShow = _detailedEvent ?? widget.event;
    final isEventPrivate = eventToShow.isPrivate || widget.isPrivate;

    if (!isEventPrivate) {
      final urlEntrades = eventToShow.urlEntrades;
      final urlWeb = eventToShow.urlWeb;

      final String? targetUrl =
          (urlEntrades != null && urlEntrades.trim().isNotEmpty)
          ? urlEntrades
          : ((urlWeb != null && urlWeb.trim().isNotEmpty) ? urlWeb : null);

      if (targetUrl != null) {
        final uri = Uri.tryParse(targetUrl);
        if (uri != null) {
          try {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
            }
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.noWebAssociada)));
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.noWebAssociada)));
        }
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final eventId = int.parse(widget.event.id);
      final result = await _eventService.requestAccess(eventId);

      if (mounted) {
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.solicitudEnviadaAmbNotificacio),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']?.toString() ?? ''),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleAttendance(AppLocalizations l10n) async {
    setState(() => _isAttendLoading = true);
    try {
      final eventId = int.parse(widget.event.id);
      final result = await _eventService.registerAttendance(eventId);

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _isAttending = true;
        });
        final alreadyRegistered = result['already_registered'] == true;
        if (!alreadyRegistered) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.solicitudEnviadaCorrectament),
              backgroundColor: Colors.green,
            ),
          );
        }
        await _showCalendarDialog(l10n);
      } else {
        if (result['already_registered'] == true) {
          setState(() {
            _isAttending = true;
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']?.toString() ?? ''),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAttendLoading = false);
      }
    }
  }

  Future<void> _handleCancelAttendance(AppLocalizations l10n) async {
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

    setState(() => _isAttendLoading = true);
    try {
      final result = await _eventService.unregisterAttendance(
        int.parse(widget.event.id),
      );
      if (!mounted) return;
      if (result['success'] == true) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _isAttendLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message']?.toString() ?? l10n.errorCancellarInscripcio,
              style: const TextStyle(fontFamily: 'Outfit'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAttendLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.errorCancellarInscripcio,
              style: const TextStyle(fontFamily: 'Outfit'),
            ),
          ),
        );
      }
    }
  }

  Future<void> _showCalendarDialog(AppLocalizations l10n) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.calendar_month_rounded,
              color: AppColors.primary,
              size: 28,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.guardarAGoogleCalendar,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(l10n.volsAfegirEsdeveniment),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.noGracies),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.add, color: Colors.white),
            label: Text(
              l10n.siAfegir,
              style: const TextStyle(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _addToCalendar(l10n);
    }
  }

  Future<void> _addToCalendar(AppLocalizations l10n) async {
    try {
      final eventId = int.parse(widget.event.id);
      final result = await _eventService.addToGoogleCalendar(eventId);

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? l10n.afegitAlCalendari),
            backgroundColor: Colors.green,
          ),
        );
        final link = result['calendar_link'];
        if (link != null && link.isNotEmpty) {
          final uri = Uri.tryParse(link);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
            if (!mounted) return;
          }
        }
      } else if (result['needs_auth'] == true) {
        final authUrl = result['auth_url'];
        if (authUrl != null && authUrl.isNotEmpty) {
          final uri = Uri.tryParse(authUrl);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
            if (!mounted) return;
          } else {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.noPodenObrirAutenticacio),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']?.toString() ?? ''),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
