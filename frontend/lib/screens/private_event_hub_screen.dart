import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../gen_l10n/app_localizations.dart';
import '../models/owned_event_model.dart';
import '../services/private_event_service.dart';
import '../utils/constants.dart';
import '../utils/media_url.dart';
import '../utils/owned_event_labels.dart';
import 'chat_screen.dart';
import 'edit_private_event_screen.dart';
import 'participants_screen.dart';
import 'qr_scanner_screen.dart';

class PrivateEventHubScreen extends StatefulWidget {
  final OwnedEventModel event;
  final PrivateEventService service;

  PrivateEventHubScreen({
    super.key,
    required this.event,
    PrivateEventService? service,
  }) : service = service ?? PrivateEventService();

  @override
  State<PrivateEventHubScreen> createState() => _PrivateEventHubScreenState();
}

class _PrivateEventHubScreenState extends State<PrivateEventHubScreen> {
  bool _loadingCounts = false;
  int? _pendingRequests;
  int? _acceptedParticipants;
  bool _edited = false;

  @override
  void initState() {
    super.initState();
    if (widget.event.isPrivate) {
      _loadCounts();
    }
  }

  Future<void> _loadCounts() async {
    setState(() => _loadingCounts = true);
    try {
      final results = await Future.wait([
        widget.service.getReceivedRequests(widget.event.eventoUsuarioId),
        widget.service.getParticipants(widget.event.eventoUsuarioId),
      ]);
      if (!mounted) return;
      final requests = results[0];
      final participants = results[1];
      setState(() {
        _pendingRequests = requests
            .where((r) => r['estado'] == 'pendiente')
            .length;
        _acceptedParticipants = participants
            .where((r) => r['estado'] == 'aceptada')
            .length;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _pendingRequests = null;
          _acceptedParticipants = null;
        });
      }
    } finally {
      if (mounted) setState(() => _loadingCounts = false);
    }
  }

  Future<void> _openParticipants(int tabIndex) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ParticipantsScreen(
          eventoUsuarioId: widget.event.eventoUsuarioId,
          eventTitle: widget.event.title,
          service: widget.service,
          initialTabIndex: tabIndex,
        ),
      ),
    );
    if (!mounted) return;
    await _loadCounts();
  }

  Future<void> _openEdit() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditPrivateEventScreen(event: widget.event),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      _edited = true;
      setState(() {});
    }
  }

  Future<void> _openScanner() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QrScannerScreen(
          eventoId: widget.event.eventoUsuarioId,
          eventTitle: widget.event.title,
          service: widget.service,
        ),
      ),
    );
  }

  Future<void> _openChat() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          eventoId: widget.event.eventoId,
          eventoTitulo: widget.event.title,
        ),
      ),
    );
  }

  void _showShareSheet() {
    final l10n = AppLocalizations.of(context)!;
    final code = widget.event.eventoId.toString();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.codiEsdeveniment,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.compartirCodiDescripcio,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                code,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 36,
                  letterSpacing: 2,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.codiCopiat),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: Text(l10n.copiarCodi),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Share.share(
                          '${widget.event.title} — ${l10n.codiEsdeveniment}: $code',
                          subject: widget.event.title,
                        );
                      },
                      icon: const Icon(Icons.share_rounded),
                      label: Text(l10n.compartirCodiAcces),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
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

  Widget _imageFallback() {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      child: const Center(
        child: Icon(Icons.event_rounded, size: 56, color: Colors.white54),
      ),
    );
  }

  Widget? _countBadge(int? count) {
    if (_loadingCounts) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (count == null || count <= 0) return null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        count.toString(),
        style: const TextStyle(
          fontFamily: 'Outfit',
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    required VoidCallback onTap,
    Key? key,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        key: key,
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              )
            : null,
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded, size: 22),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final event = widget.event;
    final isPrivate = event.isPrivate;
    final imageUrl = resolveMediaUrl(event.imagenUrl);
    final hasImage = imageUrl.isNotEmpty;
    final locationLine = [
      if (event.ciudad != null && event.ciudad!.isNotEmpty) event.ciudad,
      if (event.direccion.isNotEmpty) event.direccion,
    ].whereType<String>().join(' · ');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppColors.background,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(_edited),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasImage)
                    CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, url, error) => _imageFallback(),
                    )
                  else
                    _imageFallback(),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black45],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Chip(
                        label: Text(
                          isPrivate ? l10n.privat : l10n.publicLabel,
                          style: const TextStyle(fontFamily: 'Outfit'),
                        ),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: isPrivate
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : Colors.grey.shade200,
                      ),
                      if (event.categoriaNombre != null)
                        Chip(
                          label: Text(
                            event.categoriaNombre!,
                            style: const TextStyle(fontFamily: 'Outfit'),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${l10n.iniciColon} ${formatOwnedEventStartLabel(event)}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      color: Colors.grey.shade700,
                    ),
                  ),
                  if (event.fechaFin != null)
                    Text(
                      '${l10n.fiColon} ${formatOwnedEventDate(event.fechaFin)}',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        color: Colors.grey.shade700,
                      ),
                    ),
                  Text(
                    '${l10n.maxParticipantsColon} ${event.maxParticipantes}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      color: Colors.grey.shade700,
                    ),
                  ),
                  if (locationLine.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      locationLine,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    l10n.gestionarElMeuEvent,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isPrivate) ...[
                    _actionTile(
                      key: const ValueKey('hub-action-requests'),
                      icon: Icons.inbox_outlined,
                      title: l10n.solicitudsAcceso,
                      subtitle: l10n.solicitudsPendents(_pendingRequests ?? 0),
                      trailing: _countBadge(_pendingRequests),
                      onTap: () => _openParticipants(0),
                    ),
                    _actionTile(
                      icon: Icons.people_outline,
                      title: l10n.participants,
                      subtitle: l10n.participantsAcceptats(
                        _acceptedParticipants ?? 0,
                      ),
                      trailing: _countBadge(_acceptedParticipants),
                      onTap: () => _openParticipants(1),
                    ),
                    _actionTile(
                      key: const ValueKey('hub-action-chat'),
                      icon: Icons.chat_bubble_outline,
                      title: l10n.chatDelEsdeveniment,
                      onTap: _openChat,
                    ),
                  ],
                  _actionTile(
                    icon: Icons.edit_outlined,
                    title: l10n.editarEsdeveniment,
                    onTap: _openEdit,
                  ),
                  if (isPrivate) ...[
                    _actionTile(
                      icon: Icons.share_rounded,
                      title: l10n.compartirCodiAcces,
                      onTap: _showShareSheet,
                    ),
                    _actionTile(
                      key: const ValueKey('hub-action-scan'),
                      icon: Icons.qr_code_scanner,
                      title: l10n.escanejarEntrades,
                      onTap: _openScanner,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
