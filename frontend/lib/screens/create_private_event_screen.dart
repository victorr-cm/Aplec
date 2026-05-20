import 'dart:async';
import 'dart:io';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/private_event_service.dart';
import '../services/geocoding_service.dart';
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
  final _maxParticipantsController = TextEditingController(text: '10');
  final _searchController = TextEditingController();

  final _geocodingService = GeocodingService();
  final _mapController = MapController();
  LatLng _currentLocation = const LatLng(41.3851, 2.1734);

  List<GeocodingResult> _suggestions = [];
  bool _showSuggestions = false;
  bool _isSearching = false;
  GeocodingResult? _selectedLocation;

  DateTime _fechaInicio = DateTime.now().add(const Duration(days: 1));
  DateTime? _fechaFin;
  bool _isSubmitting = false;
  String? _imagePath;

  Timer? _debounceTimer;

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
    _debounceTimer?.cancel();
    _titleController.dispose();
    _descriptionController.dispose();
    _maxParticipantsController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    if (_selectedLocation != null) {
      setState(() => _selectedLocation = null);
    }
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 600), () {
      _fetchSuggestions(value.trim());
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    if (query.length < 3) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }
    setState(() => _isSearching = true);
    final results = await _geocodingService.searchAddress(query);
    if (mounted) {
      setState(() {
        _suggestions = results;
        _showSuggestions = results.isNotEmpty;
        _isSearching = false;
      });
    }
  }

  void _selectSuggestion(GeocodingResult result) {
    setState(() {
      _selectedLocation = result;
      _currentLocation = result.location;
      _suggestions = [];
      _showSuggestions = false;
      _searchController.text = result.address;
    });
    _mapController.move(result.location, 15.0);
  }

  Future<void> _onMapTap(LatLng point) async {
    setState(() => _currentLocation = point);
    final result = await _geocodingService.reverseGeocode(point);
    if (result != null && mounted) {
      setState(() {
        _selectedLocation = result;
        _searchController.text = result.address;
      });
    }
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
    if (_selectedLocation == null) {
      _showMessage(l10n.seleccionaUnaDireccio, isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await widget.service.createPrivateEvent(
        titulo: titulo,
        descripcion: descripcion,
        fechaInicio: _fechaInicio,
        fechaFin: _fechaFin,
        direccion: _selectedLocation!.streetAddress,
        municipio: _selectedLocation!.city ?? '',
        codigoPostal: _selectedLocation!.postcode ?? '',
        provincia: _selectedLocation!.provinceFromPostcode,
        lat: _currentLocation.latitude,
        lon: _currentLocation.longitude,
        maxParticipantes: maxParticipantes,
        imagePath: _imagePath,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showMessage(l10n.esdevenimentPrivatCreat);
        if (mounted) Navigator.pop(context);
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
              TextField(
                controller: _maxParticipantsController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.maxParticipantsLabel,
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
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  labelText: l10n.buscarDireccio,
                  border: const OutlineInputBorder(),
                  prefixIcon: _isSearching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Icon(Icons.search),
                  suffixIcon: _selectedLocation != null
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : null,
                ),
              ),
              if (_showSuggestions && _suggestions.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 4),
                    ],
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _suggestions.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1, thickness: 1),
                    itemBuilder: (_, i) => ListTile(
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: Colors.grey,
                      ),
                      title: Text(
                        _suggestions[i].name,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        _suggestions[i].address,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _selectSuggestion(_suggestions[i]),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                l10n.ubicacioEsdeveniment,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 200,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _currentLocation,
                      initialZoom: 13.0,
                      onTap: (tapPosition, point) => _onMapTap(point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://{s}.basemaps.cartocdn.com/light_nolabels/{z}/{x}/{y}{r}.png',
                        userAgentPackageName: 'com.aplec.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _currentLocation,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_on,
                              color: AppColors.primary,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.tocaElMapa,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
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
