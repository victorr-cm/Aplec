import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/proximos_events_service.dart';
import '../utils/constants.dart';

/// Shows a bottom sheet with the QR code for a private event entry.
/// Can be called from [MyEntradesScreen] or [EventDetailScreen].
void showEntradaBottomSheet(
  BuildContext context, {
  required String tokenQr,
  required String titulo,
  required bool tokenQrUsat,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _EntradaBottomSheet(
      tokenQr: tokenQr,
      titulo: titulo,
      tokenQrUsat: tokenQrUsat,
    ),
  );
}

class _EntradaBottomSheet extends StatelessWidget {
  final String tokenQr;
  final String titulo;
  final bool tokenQrUsat;

  const _EntradaBottomSheet({
    required this.tokenQr,
    required this.titulo,
    required this.tokenQrUsat,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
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
            titulo,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          if (tokenQrUsat)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: Colors.green,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.entradaValidada,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              l10n.mostrarEntrada,
              style: TextStyle(
                fontFamily: 'Outfit',
                color: Colors.grey.shade500,
                fontSize: 13,
              ),
            ),
          const SizedBox(height: 20),
          QrImageView(data: tokenQr, version: QrVersions.auto, size: 240),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ─── Wallet Screen ──────────────────────────────────────────────────────────

class MyEntradesScreen extends StatefulWidget {
  final ProximosEventsService? serviceOverride;

  const MyEntradesScreen({super.key, this.serviceOverride});

  @override
  State<MyEntradesScreen> createState() => _MyEntradesScreenState();
}

class _MyEntradesScreenState extends State<MyEntradesScreen> {
  late final ProximosEventsService _service;
  bool _isLoading = true;
  String? _error;
  List<ProximoEventoModel> _entrades = const [];

  @override
  void initState() {
    super.initState();
    _service = widget.serviceOverride ?? ProximosEventsService();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final all = await _service.getProximos();
      if (!mounted) return;
      setState(() {
        _entrades = all.where((e) => e.esPrivado && e.tokenQr != null).toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
          l10n.lesMevesEntrades,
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
        onRefresh: _load,
        color: AppColors.primary,
        child: _buildBody(l10n),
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
              padding: const EdgeInsets.all(24),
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
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _load,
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

    if (_entrades.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 64,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.noTensEntrades,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15,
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
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      itemCount: _entrades.length,
      separatorBuilder: (_, i) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _EntradaCard(event: _entrades[i]),
    );
  }
}

class _EntradaCard extends StatelessWidget {
  final ProximoEventoModel event;

  const _EntradaCard({required this.event});

  String _formatDate(DateTime? date) {
    if (date == null) return '–';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final validated = event.tokenQrUsat;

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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: validated
                    ? Colors.green.withValues(alpha: 0.1)
                    : AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                validated
                    ? Icons.check_circle_rounded
                    : Icons.confirmation_number_outlined,
                color: validated ? Colors.green : AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.titulo,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatDate(event.fechaInicio),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  if (validated) ...[
                    const SizedBox(height: 3),
                    Text(
                      l10n.entradaValidada,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () => showEntradaBottomSheet(
                context,
                tokenQr: event.tokenQr!,
                titulo: event.titulo,
                tokenQrUsat: event.tokenQrUsat,
              ),
              icon: const Icon(Icons.qr_code_2_rounded, size: 18),
              label: Text(
                l10n.veureLaEntrada,
                style: const TextStyle(fontFamily: 'Outfit', fontSize: 13),
              ),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
