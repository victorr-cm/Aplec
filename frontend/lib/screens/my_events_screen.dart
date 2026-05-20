import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../gen_l10n/app_localizations.dart';
import '../models/owned_event_model.dart';
import '../services/private_event_service.dart';
import '../utils/constants.dart';
import 'create_private_event_screen.dart';
import 'edit_private_event_screen.dart';
import 'participants_screen.dart';
import 'qr_scanner_screen.dart';

class MyEventsScreen extends StatefulWidget {
  final PrivateEventService service;

  // ignore: use_super_parameters
  MyEventsScreen({Key? key, PrivateEventService? service})
    : service = service ?? PrivateEventService(),
      super(key: key);

  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen> {
  bool _isLoading = true;
  String? _error;
  List<OwnedEventModel> _events = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final rawItems = await widget.service.getMyEvents();
      final events = rawItems.map(_buildOwnedEvent).toList();

      if (!mounted) return;
      setState(() {
        _events = events;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  OwnedEventModel _buildOwnedEvent(Map<String, dynamic> raw) {
    final eventoUsuarioId = _toInt(raw['id']);
    final eventoId = _toInt(raw['evento_id']);
    final maxParticipantes = _toInt(raw['max_participantes']);
    final visibilidad = (raw['visibilidad'] ?? '').toString();
    final title = (raw['titulo'] ?? 'Evento #$eventoId').toString();
    final description = (raw['descripcion'] ?? '').toString();
    final fechaInicio = _parseDate(raw['fecha_inicio']);
    final fechaFin = _parseDate(raw['fecha_fin']);
    final imagenUrl = raw['imagen_url']?.toString();
    final ocultarFechas = raw['ocultar_fechas'] == true;
    final esPermanente = raw['es_permanente'] == true;
    final modalidad = raw['modalidad']?.toString();

    final ubicacion = raw['ubicacion'] as Map<String, dynamic>? ?? {};
    final direccion = (ubicacion['direccion'] ?? '').toString();
    final municipio = (ubicacion['municipio'] ?? '').toString();
    final codigoPostal = (ubicacion['codigo_postal'] ?? '').toString();
    final provincia = (ubicacion['region'] ?? '').toString();

    return OwnedEventModel(
      eventoUsuarioId: eventoUsuarioId,
      eventoId: eventoId,
      title: title,
      description: description,
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      maxParticipantes: maxParticipantes,
      visibilidad: visibilidad,
      direccion: direccion,
      municipio: municipio,
      codigoPostal: codigoPostal,
      provincia: provincia,
      imagenUrl: imagenUrl,
      ocultarFechas: ocultarFechas,
      esPermanente: esPermanente,
      modalidad: modalidad,
    );
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d/$m/$y';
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

  String _formatEventDateLabel(OwnedEventModel event) {
    final hideDates =
        event.ocultarFechas ||
        event.esPermanente ||
        _hasWildcardDate(event.fechaInicio, event.fechaFin);
    if (hideDates) {
      return _isVirtual(event.modalidad) ? 'Actividad Virtual' : 'Permanent';
    }
    return _formatDate(event.fechaInicio);
  }

  Future<void> _openEdit(OwnedEventModel event) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EditPrivateEventScreen(event: event)),
    );

    if (!mounted) return;
    await _loadData();
  }

  Future<void> _openParticipants(OwnedEventModel event) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ParticipantsScreen(
          eventoUsuarioId: event.eventoUsuarioId,
          eventTitle: event.title,
        ),
      ),
    );
  }

  Future<void> _openScanner(OwnedEventModel event) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QrScannerScreen(
          eventoId: event.eventoUsuarioId,
          eventTitle: event.title,
          service: widget.service,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.elsmeusEsdeveniments),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => CreatePrivateEventScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          AppLocalizations.of(context)!.crearEsdevenimentPrivat,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: RefreshIndicator(onRefresh: _loadData, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_error!),
            ),
          ),
        ],
      );
    }

    if (_events.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          Center(child: Text(AppLocalizations.of(context)!.encaraNoHasCriat)),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _events.length,
      separatorBuilder: (_, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final l10n = AppLocalizations.of(context)!;
        final event = _events[index];
        final isPrivate = event.visibilidad == 'privado';

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(isPrivate ? l10n.privat : l10n.publicLabel),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${l10n.iniciColon} ${_formatEventDateLabel(event)}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                Text(
                  '${l10n.fiColon} ${_formatDate(event.fechaFin)}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                Text(
                  '${l10n.maxParticipantsColon} ${event.maxParticipantes}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openEdit(event),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.editar),
                      ),
                    ),
                    if (isPrivate) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _openParticipants(event),
                          icon: const Icon(Icons.people_outlined),
                          label: Text(l10n.participants),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (isPrivate) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openScanner(event),
                          icon: const Icon(Icons.qr_code_scanner),
                          label: Text(l10n.escanejar),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.share),
                        tooltip: l10n.codiEsdeveniment,
                        onPressed: () => Share.share(
                          '${event.eventoId}',
                          subject: event.title,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
