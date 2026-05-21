import 'package:flutter/material.dart';
import '../gen_l10n/app_localizations.dart';
import '../models/event_model.dart';
import '../utils/constants.dart';
import '../services/private_event_service.dart';
import 'event_detail_screen.dart';

class JoinByCodeDialog extends StatefulWidget {
  final PrivateEventService service;

  JoinByCodeDialog({super.key, PrivateEventService? service})
    : service = service ?? PrivateEventService();

  @override
  State<JoinByCodeDialog> createState() => _JoinByCodeDialogState();
}

class _JoinByCodeDialogState extends State<JoinByCodeDialog> {
  final _controller = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final raw = _controller.text.trim();
    final id = int.tryParse(raw);
    if (id == null || id <= 0) {
      setState(() => _error = 'Introduce un código válido.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await widget.service.getEventDetail(id);
      if (!mounted) return;

      final esPrivado = (data['es_privado'] as bool?) ?? false;
      if (!esPrivado) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Este evento no es privado.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Build EventModel from the detail response using fromJson
      final event = EventModel.fromJson(data);

      if (mounted) {
        Navigator.of(context).pop(); // close dialog
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EventDetailScreen(event: event, isPrivate: true),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Evento no encontrado.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.unirsPerCodi),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l10n.cercaEsdevenimentPrivat,
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelar),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _search,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(l10n.buscar),
        ),
      ],
    );
  }
}
