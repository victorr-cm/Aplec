import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/private_event_service.dart';
import '../utils/constants.dart';

class CreatePrivateEventScreen extends StatefulWidget {
  final PrivateEventService service;

  // ignore: use_super_parameters
  CreatePrivateEventScreen({Key? key, PrivateEventService? service})
    : service = service ?? PrivateEventService(),
      super(key: key);

  @override
  State<CreatePrivateEventScreen> createState() =>
      _CreatePrivateEventScreenState();
}

class _CreatePrivateEventScreenState extends State<CreatePrivateEventScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _direccionController = TextEditingController();
  final _municipioController = TextEditingController();
  final _codigoPostalController = TextEditingController();
  final _provinciaController = TextEditingController();
  final _maxParticipantsController = TextEditingController(text: '10');

  DateTime _fechaInicio = DateTime.now().add(const Duration(days: 1));
  DateTime? _fechaFin;
  bool _isSubmitting = false;
  String? _imagePath;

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

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _direccionController.dispose();
    _municipioController.dispose();
    _codigoPostalController.dispose();
    _provinciaController.dispose();
    _maxParticipantsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _imagePath = picked.path);
  }

  Future<void> _pickFechaInicio() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaInicio,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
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
      lastDate: DateTime(_fechaInicio.year + 3),
    );

    if (picked == null) return;

    setState(() => _fechaFin = picked);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final titulo = _titleController.text.trim();
    final descripcion = _descriptionController.text.trim();
    final direccion = _direccionController.text.trim();
    final municipio = _municipioController.text.trim();
    final codigoPostal = _codigoPostalController.text.trim();
    final provincia = _provinciaController.text.trim();
    final maxParticipantes =
        int.tryParse(_maxParticipantsController.text.trim()) ?? 1;

    if (titulo.isEmpty) {
      _showMessage(l10n.titolObligatori, isError: true);
      return;
    }
    if (_containsEmoji(titulo)) {
      _showMessage(l10n.titolNoEmojis, isError: true);
      return;
    }
    if (maxParticipantes <= 0) {
      _showMessage(l10n.maxParticipantsMajorQue0, isError: true);
      return;
    }
    if (direccion.isEmpty) {
      _showMessage(l10n.direccioObligatoria, isError: true);
      return;
    }
    if (municipio.isEmpty) {
      _showMessage(l10n.municipiObligatori, isError: true);
      return;
    }
    if (codigoPostal.isEmpty) {
      _showMessage(l10n.codiPostalObligatori, isError: true);
      return;
    }
    if (provincia.isEmpty) {
      _showMessage(l10n.provinciaObligatoria, isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await widget.service.createPrivateEvent(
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

      if (result['success'] == true) {
        _showMessage(l10n.esdevenimentPrivatCreat);
        _titleController.clear();
        _descriptionController.clear();
        setState(() {
          _fechaFin = null;
        });
      } else {
        _showMessage(
          result['message']?.toString() ?? l10n.errorCrearEsdeveniment,
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage(l10n.errorConnexioServidor, isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  String _dateLabel(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d/$m/$y';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.crearEsdevenimentPrivat),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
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
                label: Text('${l10n.iniciColon} ${_dateLabel(_fechaInicio)}'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickFechaFin,
                icon: const Icon(Icons.event_available),
                label: Text(
                  _fechaFin == null
                      ? l10n.fiOpcional
                      : '${l10n.fiColon} ${_dateLabel(_fechaFin!)}',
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
                  child: _imagePath == null
                      ? Column(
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
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(_imagePath!),
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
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
                    : const Icon(Icons.add_circle_outline),
                label: Text(
                  _isSubmitting ? l10n.creant : l10n.crearEsdevenimentPrivat,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
