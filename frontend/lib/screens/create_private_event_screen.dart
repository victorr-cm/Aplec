import 'package:flutter/material.dart';

import '../services/private_event_service.dart';
import '../utils/constants.dart';

class CreatePrivateEventScreen extends StatefulWidget {
  final PrivateEventService service;

  // ignore: use_super_parameters
  CreatePrivateEventScreen({
    Key? key,
    PrivateEventService? service,
  })  : service = service ?? PrivateEventService(),
        super(key: key);

  @override
  State<CreatePrivateEventScreen> createState() =>
      _CreatePrivateEventScreenState();
}

class _CreatePrivateEventScreenState extends State<CreatePrivateEventScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _latController = TextEditingController(text: '41.3851');
  final _lonController = TextEditingController(text: '2.1734');
  final _maxParticipantsController = TextEditingController(text: '10');

  DateTime _fechaInicio = DateTime.now().add(const Duration(days: 1));
  DateTime? _fechaFin;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _latController.dispose();
    _lonController.dispose();
    _maxParticipantsController.dispose();
    super.dispose();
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
    final titulo = _titleController.text.trim();
    final descripcion = _descriptionController.text.trim();
    final lat = double.tryParse(_latController.text.trim());
    final lon = double.tryParse(_lonController.text.trim());
    final maxParticipantes =
        int.tryParse(_maxParticipantsController.text.trim()) ?? 1;

    if (titulo.isEmpty) {
      _showMessage('El titulo es obligatorio.', isError: true);
      return;
    }
    if (lat == null || lon == null) {
      _showMessage('Latitud y longitud deben ser numericas.', isError: true);
      return;
    }
    if (maxParticipantes <= 0) {
      _showMessage('Max participantes debe ser mayor que 0.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await widget.service.createPrivateEvent(
        titulo: titulo,
        descripcion: descripcion,
        fechaInicio: _fechaInicio,
        fechaFin: _fechaFin,
        lat: lat,
        lon: lon,
        maxParticipantes: maxParticipantes,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showMessage('Evento privado creado correctamente.');
        _titleController.clear();
        _descriptionController.clear();
        setState(() {
          _fechaFin = null;
        });
      } else {
        _showMessage(
          result['message']?.toString() ?? 'Error al crear evento.',
          isError: true,
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Error de conexion con el servidor.', isError: true);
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Crear evento privado'),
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
                decoration: const InputDecoration(
                  labelText: 'Titulo *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Descripcion',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickFechaInicio,
                icon: const Icon(Icons.event),
                label: Text('Inicio: ${_dateLabel(_fechaInicio)}'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickFechaFin,
                icon: const Icon(Icons.event_available),
                label: Text(
                  _fechaFin == null
                      ? 'Fin (opcional)'
                      : 'Fin: ${_dateLabel(_fechaFin!)}',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _latController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Latitud *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _lonController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Longitud *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _maxParticipantsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Max participantes',
                  border: OutlineInputBorder(),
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
                  _isSubmitting ? 'Creando...' : 'Crear evento privado',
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
