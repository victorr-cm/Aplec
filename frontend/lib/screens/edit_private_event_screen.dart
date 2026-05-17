import 'package:flutter/material.dart';

import '../gen_l10n/app_localizations.dart';
import '../models/owned_event_model.dart';
import '../services/private_event_service.dart';
import '../utils/constants.dart';

class EditPrivateEventScreen extends StatefulWidget {
  final OwnedEventModel event;

  const EditPrivateEventScreen({super.key, required this.event});

  @override
  State<EditPrivateEventScreen> createState() => _EditPrivateEventScreenState();
}

class _EditPrivateEventScreenState extends State<EditPrivateEventScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _maxParticipantsController;

  final PrivateEventService _service = PrivateEventService();

  late DateTime _fechaInicio;
  DateTime? _fechaFin;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _titleController = TextEditingController(text: widget.event.title);
    _descriptionController = TextEditingController(
      text: widget.event.description,
    );
    _maxParticipantsController = TextEditingController(
      text: widget.event.maxParticipantes.toString(),
    );

    _fechaInicio =
        widget.event.fechaInicio ?? DateTime(now.year, now.month, now.day);
    _fechaFin = widget.event.fechaFin;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _maxParticipantsController.dispose();
    super.dispose();
  }

  Future<void> _pickFechaInicio() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaInicio,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked == null) return;

    setState(() {
      _fechaInicio = picked;
      if (_fechaFin != null && _fechaFin!.isBefore(_fechaInicio)) {
        _fechaFin = _fechaInicio;
      }
    });
  }

  Future<void> _pickFechaFin() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaFin ?? _fechaInicio,
      firstDate: _fechaInicio,
      lastDate: DateTime(2100),
    );

    if (picked == null) return;
    setState(() => _fechaFin = picked);
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d/$m/$y';
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final titulo = _titleController.text.trim();
    final descripcion = _descriptionController.text.trim();
    final maxParticipantes = int.tryParse(
      _maxParticipantsController.text.trim(),
    );

    if (titulo.isEmpty) {
      _showMessage(l10n.titolObligatori, isError: true);
      return;
    }

    if (maxParticipantes == null || maxParticipantes <= 0) {
      _showMessage(l10n.maxParticipantsMajorQue0, isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final result = await _service.updatePrivateEvent(
      eventId: widget.event.eventoId,
      titulo: titulo,
      descripcion: descripcion,
      fechaInicio: _fechaInicio,
      fechaFin: _fechaFin,
      maxParticipantes: maxParticipantes,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      _showMessage(l10n.esdevenimentActualitzat);
      Navigator.of(context).pop(true);
      return;
    }

    _showMessage(
      result['message']?.toString() ?? l10n.noPodenActualitzar,
      isError: true,
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.editarEsdeveniment),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: l10n.titolLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: l10n.descripcioLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickFechaInicio,
              icon: const Icon(Icons.event),
              label: Text('${l10n.iniciColon} ${_formatDate(_fechaInicio)}'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickFechaFin,
              icon: const Icon(Icons.event_available),
              label: Text(
                _fechaFin == null
                    ? l10n.fiOpcional
                    : '${l10n.fiColon} ${_formatDate(_fechaFin!)}',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _maxParticipantsController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.maxParticipantsLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isSubmitting ? l10n.desant : l10n.desaCanvis),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
