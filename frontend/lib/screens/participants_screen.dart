import 'package:flutter/material.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/private_event_service.dart';
import '../utils/constants.dart';

class ParticipantsScreen extends StatelessWidget {
  final int eventoUsuarioId;
  final String eventTitle;
  final PrivateEventService service;
  final int initialTabIndex;

  ParticipantsScreen({
    super.key,
    required this.eventoUsuarioId,
    required this.eventTitle,
    PrivateEventService? service,
    this.initialTabIndex = 0,
  }) : service = service ?? PrivateEventService();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tabIndex = initialTabIndex.clamp(0, 1);

    return DefaultTabController(
      length: 2,
      initialIndex: tabIndex,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(eventTitle),
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.solicituds),
              Tab(text: l10n.participants),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _SolicitudsTab(eventoUsuarioId: eventoUsuarioId, service: service),
            _ParticipantsTab(
              eventoUsuarioId: eventoUsuarioId,
              service: service,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Solicituds Tab ────────────────────────────────────────────────────────────

class _SolicitudsTab extends StatefulWidget {
  final int eventoUsuarioId;
  final PrivateEventService service;

  const _SolicitudsTab({required this.eventoUsuarioId, required this.service});

  @override
  State<_SolicitudsTab> createState() => _SolicitudsTabState();
}

class _SolicitudsTabState extends State<_SolicitudsTab> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await widget.service.getReceivedRequests(
        widget.eventoUsuarioId,
      );
      if (!mounted) return;
      // Only show pendiente
      final pending = data.where((r) => r['estado'] == 'pendiente').toList();
      setState(() => _items = pending);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _respond(
    Map<String, dynamic> item,
    String estado,
    String successMsg,
  ) async {
    final solicitudId = item['id'] as int;
    final result = await widget.service.respondToRequest(
      eventoUsuarioId: widget.eventoUsuarioId,
      solicitudId: solicitudId,
      estado: estado,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      setState(
        () => _items = _items.where((r) => r['id'] != solicitudId).toList(),
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMsg)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message']?.toString() ?? 'Error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _load,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Reintenta'),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return const Center(
        child: Text(
          'No hi ha sol·licituds pendents',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _items.length,
        separatorBuilder: (context, idx) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = _items[index];
          final username =
              item['solicitante_username'] as String? ??
              'Usuario #${item['id']}';

          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      username.isNotEmpty ? username[0].toUpperCase() : '?',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      username,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        _respond(item, 'aceptada', 'Sol·licitud acceptada.'),
                    style: TextButton.styleFrom(foregroundColor: Colors.green),
                    child: const Text('Acceptar'),
                  ),
                  TextButton(
                    onPressed: () =>
                        _respond(item, 'rechazada', 'Sol·licitud rebutjada.'),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Rebutjar'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Participants Tab ──────────────────────────────────────────────────────────

class _ParticipantsTab extends StatefulWidget {
  final int eventoUsuarioId;
  final PrivateEventService service;

  const _ParticipantsTab({
    required this.eventoUsuarioId,
    required this.service,
  });

  @override
  State<_ParticipantsTab> createState() => _ParticipantsTabState();
}

class _ParticipantsTabState extends State<_ParticipantsTab> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await widget.service.getParticipants(widget.eventoUsuarioId);
      if (!mounted) return;
      // Filter: only aceptada records
      final accepted = data.where((r) => r['estado'] == 'aceptada').toList();
      setState(() => _items = accepted);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cancel(Map<String, dynamic> item) async {
    final solicitudId = item['id'] as int;
    final result = await widget.service.cancelParticipant(
      eventoUsuarioId: widget.eventoUsuarioId,
      solicitudId: solicitudId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      setState(
        () => _items = _items.where((r) => r['id'] != solicitudId).toList(),
      );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Participant cancel·lat.')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message']?.toString() ?? 'Error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _load,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Reintenta'),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return const Center(
        child: Text(
          'No hi ha participants',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _items.length,
        separatorBuilder: (context, idx) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = _items[index];
          final username =
              item['solicitante_username'] as String? ??
              'Usuario #${item['id']}';

          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      username.isNotEmpty ? username[0].toUpperCase() : '?',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Status badge: QR validat vs. pendent d'entrada
                  Builder(
                    builder: (context) {
                      final qrUsat = (item['token_qr_usado'] as bool?) ?? false;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: qrUsat
                              ? Colors.green.withValues(alpha: 0.12)
                              : Colors.orange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              qrUsat
                                  ? Icons.check_circle_rounded
                                  : Icons.qr_code_2_rounded,
                              size: 12,
                              color: qrUsat ? Colors.green : Colors.orange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              qrUsat
                                  ? 'Entrada validada ✓'
                                  : 'Pendent d\'entrada',
                              style: TextStyle(
                                color: qrUsat ? Colors.green : Colors.orange,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                fontFamily: 'Outfit',
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 20),
                    onSelected: (value) {
                      if (value == 'cancel') _cancel(item);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'cancel',
                        child: Row(
                          children: [
                            Icon(
                              Icons.person_remove_outlined,
                              color: Colors.red,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Cancel·lar participant',
                                style: TextStyle(color: Colors.red),
                                overflow: TextOverflow.ellipsis,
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
          );
        },
      ),
    );
  }
}
