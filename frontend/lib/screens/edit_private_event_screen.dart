import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
  static final _emojiRe = RegExp(
    r'[\u{1F300}-\u{1F9FF}'
    r'\u{2600}-\u{27BF}'
    r'\u{FE00}-\u{FE0F}'
    r'\u{1FA00}-\u{1FAFF}'
    r'\u{2300}-\u{23FF}'
    r'\u{2B50}-\u{2B55}'
    r'\u{200D}'
    r'\u{FE0F}]',
    unicode: true,
  );
  bool _containsEmoji(String text) => _emojiRe.hasMatch(text);

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _maxParticipantsController;
  late final TextEditingController _direccionController;
  late final TextEditingController _municipioController;
  late final TextEditingController _codigoPostalController;
  late final TextEditingController _provinciaController;

  final PrivateEventService _service = PrivateEventService();

  late DateTime _fechaInicio;
  DateTime? _fechaFin;
  bool _isSubmitting = false;
  bool _isDeleting = false;
  String? _imagePath;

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
    _direccionController = TextEditingController(text: widget.event.direccion);
    _municipioController = TextEditingController(text: widget.event.municipio);
    _codigoPostalController = TextEditingController(
      text: widget.event.codigoPostal,
    );
    _provinciaController = TextEditingController(text: widget.event.provincia);

    _fechaInicio =
        widget.event.fechaInicio ?? DateTime(now.year, now.month, now.day);
    _fechaFin = widget.event.fechaFin;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _maxParticipantsController.dispose();
    _direccionController.dispose();
    _municipioController.dispose();
    _codigoPostalController.dispose();
    _provinciaController.dispose();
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

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _imagePath = picked.path);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final titulo = _titleController.text.trim();
    final descripcion = _descriptionController.text.trim();
    final direccion = _direccionController.text.trim();
    final municipio = _municipioController.text.trim();
    final codigoPostal = _codigoPostalController.text.trim();
    final provincia = _provinciaController.text.trim();
    final maxParticipantes = int.tryParse(
      _maxParticipantsController.text.trim(),
    );

    if (titulo.isEmpty) {
      _showMessage(l10n.titolObligatori, isError: true);
      return;
    }

    if (_containsEmoji(titulo)) {
      _showMessage(l10n.titolNoEmojis, isError: true);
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
      direccion: direccion,
      municipio: municipio,
      codigoPostal: codigoPostal,
      provincia: provincia,
      maxParticipantes: maxParticipantes,
      imagePath: _imagePath,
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

  Future<void> _deleteEvent() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmarEliminarEsdeveniment),
        content: Text(l10n.confirmarEliminarEsdevenimentMissatge),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelar),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.eliminar),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _isDeleting = true);
    try {
      final result = await _service.deletePrivateEvent(widget.event.eventoId);
      if (!mounted) return;
      if (result['success'] == true) {
        _showMessage(l10n.esdevenimentEliminat);
        Navigator.of(context).pop(true);
      } else {
        _showMessage(
          result['message']?.toString() ?? l10n.noPodenActualitzar,
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) _showMessage(l10n.errorConnexioServidor, isError: true);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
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
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey),
                ),
                child: _imagePath != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_imagePath!),
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      )
                    : widget.event.imagenUrl != null
                    ? Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              widget.event.imagenUrl!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                            ),
                          ),
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                l10n.canviarFoto,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_a_photo,
                            size: 40,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.afegirFoto,
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _direccionController,
              decoration: InputDecoration(
                labelText: l10n.direccioLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _municipioController,
                    decoration: InputDecoration(
                      labelText: l10n.municipiLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _codigoPostalController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.codiPostalLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _provinciaController,
              decoration: InputDecoration(
                labelText: l10n.provinciaLabel,
                border: const OutlineInputBorder(),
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
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: (_isSubmitting || _isDeleting) ? null : _deleteEvent,
              icon: _isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline, color: Colors.red),
              label: Text(
                _isDeleting ? l10n.eliminant : l10n.eliminar,
                style: const TextStyle(color: Colors.red),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
