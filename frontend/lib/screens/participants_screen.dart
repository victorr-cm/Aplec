import 'package:flutter/material.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/private_event_service.dart';
import '../utils/constants.dart';

class ParticipantsScreen extends StatefulWidget {
  final int eventoUsuarioId;
  final String eventTitle;
  final PrivateEventService service;

  ParticipantsScreen({
    super.key,
    required this.eventoUsuarioId,
    required this.eventTitle,
    PrivateEventService? service,
  }) : service = service ?? PrivateEventService();

  @override
  State<ParticipantsScreen> createState() => _ParticipantsScreenState();
}

class _ParticipantsScreenState extends State<ParticipantsScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _participants = const [];
  String _selectedFilter = 'tots';

  @override
  void initState() {
    super.initState();
    _loadParticipants();
  }

  Future<void> _loadParticipants() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final participants =
          await widget.service.getParticipants(widget.eventoUsuarioId);
      if (!mounted) return;
      setState(() {
        _participants = participants;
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

  List<Map<String, dynamic>> get _filteredParticipants {
    if (_selectedFilter == 'tots') return _participants;
    final stateMap = {
      'acceptats': 'aceptado',
      'pendents': 'pendiente',
      'rebutjats': 'rechazado',
    };
    final targetState = stateMap[_selectedFilter];
    return _participants
        .where((p) => p['estado'] == targetState)
        .toList();
  }

  Color _statusColor(String estado) {
    switch (estado) {
      case 'aceptado':
        return Colors.green;
      case 'pendiente':
        return Colors.orange;
      case 'rechazado':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.eventTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFilterRow(l10n),
          Expanded(child: _buildBody(l10n)),
        ],
      ),
    );
  }

  Widget _buildFilterRow(AppLocalizations l10n) {
    final filters = [
      ('tots', l10n.tots),
      ('acceptats', l10n.acceptats),
      ('pendents', l10n.pendents),
      ('rebutjats', l10n.rebutjats),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: filters.map((filter) {
          final (key, label) = filter;
          final isSelected = _selectedFilter == key;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(label),
              selected: isSelected,
              onSelected: (_) {
                setState(() {
                  _selectedFilter = key;
                });
              },
              selectedColor: AppColors.primary.withValues(alpha: 0.2),
              checkmarkColor: AppColors.primary,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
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
                onPressed: _loadParticipants,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.reintenta),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = _filteredParticipants;

    return RefreshIndicator(
      onRefresh: _loadParticipants,
      child: filtered.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 80),
                Center(
                  child: Text(
                    l10n.noHiHaParticipants,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final participant = filtered[index];
                final username =
                    participant['username'] as String? ??
                    'Usuario #${participant['id']}';
                final estado = (participant['estado'] as String?) ?? '';
                final statusColor = _statusColor(estado);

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
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: Text(
                        username.isNotEmpty
                            ? username[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      username,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        estado,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          fontFamily: 'Outfit',
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
