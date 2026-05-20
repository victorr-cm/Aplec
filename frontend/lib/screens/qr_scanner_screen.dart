import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/private_event_service.dart';

/// Result of a QR validation attempt.
class _ScanResult {
  final bool valid;
  final bool alreadyUsed;
  final String? nombre;

  const _ScanResult({
    required this.valid,
    required this.alreadyUsed,
    this.nombre,
  });
}

class QrScannerScreen extends StatefulWidget {
  final int eventoId;
  final String eventTitle;
  final PrivateEventService service;

  /// When true, a real [MobileScanner] widget is NOT rendered — useful for
  /// unit/widget tests that cannot drive a camera.
  final bool useMockScanner;

  QrScannerScreen({
    super.key,
    required this.eventoId,
    required this.eventTitle,
    PrivateEventService? service,
    this.useMockScanner = false,
  }) : service = service ?? PrivateEventService();

  @override
  State<QrScannerScreen> createState() => QrScannerScreenState();
}

/// State is public so tests can call [onQrDetected] directly.
class QrScannerScreenState extends State<QrScannerScreen> {
  _ScanResult? _result;
  bool _processing = false;

  /// Called when a QR barcode is detected.
  /// This method is public to allow widget tests to call it directly without
  /// requiring a real camera.
  Future<void> onQrDetected(String token) async {
    if (_processing) return;
    _processing = true;

    try {
      final response = await widget.service.validateQr(
        eventoId: widget.eventoId,
        token: token,
      );

      if (!mounted) return;

      final valid = response['valid'] == true;
      final reason = response['reason']?.toString() ?? '';
      final alreadyUsed = !valid && reason == 'already_used';

      setState(() {
        _result = _ScanResult(
          valid: valid,
          alreadyUsed: alreadyUsed,
          nombre: valid ? response['nombre']?.toString() : null,
        );
        _processing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _result = const _ScanResult(valid: false, alreadyUsed: false);
        _processing = false;
      });
    }
  }

  void _continuar() {
    setState(() {
      _result = null;
      _processing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.eventTitle,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera: only in tree when waiting for a scan. Removing it from
          // the tree stops the camera cleanly without needing stop()/start().
          if (!widget.useMockScanner && _result == null)
            MobileScanner(
              onDetect: (capture) {
                final raw = capture.barcodes.firstOrNull?.rawValue;
                if (raw != null) onQrDetected(raw);
              },
              errorBuilder: (context, error) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Error escáner: ${error.errorCode.name}',
                      style: const TextStyle(color: Colors.red, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              },
            )
          else if (widget.useMockScanner)
            // In test mode, show the waiting text as the "camera" area.
            Center(
              child: Text(
                l10n.esperantCodiQR,
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ),

          // Viewfinder overlay — shown when waiting for a scan
          if (_result == null) _buildViewfinder(l10n),

          // Overlay shown when a result is available
          if (_result != null) _buildResultOverlay(context, l10n, _result!),
        ],
      ),
    );
  }

  Widget _buildViewfinder(AppLocalizations l10n) {
    return IgnorePointer(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              key: const Key('qr_viewfinder'),
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.apuntaAlCodiQR,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontFamily: 'Outfit',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultOverlay(
    BuildContext context,
    AppLocalizations l10n,
    _ScanResult result,
  ) {
    final isValid = result.valid;
    final color = isValid ? Colors.green.shade700 : Colors.red.shade700;
    final icon = isValid ? Icons.check_circle_rounded : Icons.cancel_rounded;
    final message = isValid
        ? l10n.entradaValida
        : result.alreadyUsed
        ? l10n.entradaJaEscanejada
        : l10n.entradaInvalida;

    return Container(
      color: color.withValues(alpha: 0.92),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 80),
          const SizedBox(height: 24),
          Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              fontFamily: 'Outfit',
            ),
            textAlign: TextAlign.center,
          ),
          if (isValid && result.nombre != null) ...[
            const SizedBox(height: 12),
            Text(
              result.nombre!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontFamily: 'Outfit',
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 40),
          ElevatedButton(
            onPressed: _continuar,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              l10n.continuar,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                fontFamily: 'Outfit',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
