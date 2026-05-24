// DEPRECATED: No longer reachable from navigation. Kept for reference only.
// Use ParticipantsScreen instead. See private-events change (PR1).
// TODO: Remove in a future cleanup PR.

import 'package:flutter/material.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/private_event_service.dart';
import '../utils/constants.dart';

class ManageRequestsScreen extends StatefulWidget {
  final int eventoUsuarioId;
  final String eventTitle;
  final PrivateEventService service;

  // ignore: use_super_parameters
  ManageRequestsScreen({
    Key? key,
    required this.eventoUsuarioId,
    required this.eventTitle,
    PrivateEventService? service,
  }) : service = service ?? PrivateEventService(),
       super(key: key);

  @override
  State<ManageRequestsScreen> createState() => _ManageRequestsScreenState();
}

class _ManageRequestsScreenState extends State<ManageRequestsScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _requests = const [];

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final requests = await widget.service.getReceivedRequests(
        widget.eventoUsuarioId,
      );
      if (!mounted) return;
      setState(() {
        _requests = requests;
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

  int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> _respond({
    required int solicitudId,
    required String estado,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await widget.service.respondToRequest(
      eventoUsuarioId: widget.eventoUsuarioId,
      solicitudId: solicitudId,
      estado: estado,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _requests = _requests
            .where((r) => _toInt(r['id']) != solicitudId)
            .toList(growable: false);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            estado == 'aceptada'
                ? l10n.solicitudAcceptada
                : l10n.solicitudRebutjada,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['message']?.toString() ?? l10n.noPodenRespondreSolicitud,
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.gestioSolicituds),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(onRefresh: _loadRequests, child: _buildBody()),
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

    if (_requests.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          Center(
            child: Text(
              AppLocalizations.of(
                context,
              )!.noHiHaSolicitudsPendents(widget.eventTitle),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _requests.length,
      separatorBuilder: (_, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final l10n = AppLocalizations.of(context)!;
        final req = _requests[index];
        final solicitudId = _toInt(req['id']);
        final solicitanteId = _toInt(req['solicitante']);

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.usuariNum(solicitanteId),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.solicitudNum(solicitudId),
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _respond(
                        solicitudId: solicitudId,
                        estado: 'rechazada',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      child: Text(l10n.rebutjar),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _respond(
                        solicitudId: solicitudId,
                        estado: 'aceptada',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(l10n.acceptar),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
