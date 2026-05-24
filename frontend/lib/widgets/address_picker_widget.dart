import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../gen_l10n/app_localizations.dart';
import '../services/geocoding_service.dart';
import '../utils/constants.dart';

class AddressPickerWidget extends StatefulWidget {
  final LatLng? initialCenter;
  final String? initialAddressText;
  final void Function(GeocodingResult result) onLocationSelected;

  const AddressPickerWidget({
    super.key,
    this.initialCenter,
    this.initialAddressText,
    required this.onLocationSelected,
  });

  @override
  State<AddressPickerWidget> createState() => _AddressPickerWidgetState();
}

class _AddressPickerWidgetState extends State<AddressPickerWidget> {
  final _searchController = TextEditingController();
  final _geocodingService = GeocodingService();
  final _mapController = MapController();

  late LatLng _currentLocation;
  List<GeocodingResult> _suggestions = [];
  bool _showSuggestions = false;
  bool _isSearching = false;
  GeocodingResult? _selectedLocation;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _currentLocation = widget.initialCenter ?? const LatLng(41.3851, 2.1734);
    if (widget.initialAddressText != null) {
      _searchController.text = widget.initialAddressText!;
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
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
    widget.onLocationSelected(result);
  }

  Future<void> _onMapTap(LatLng point) async {
    setState(() => _currentLocation = point);
    final result = await _geocodingService.reverseGeocode(point);
    if (result != null && mounted) {
      setState(() {
        _selectedLocation = result;
        _searchController.text = result.address;
      });
      widget.onLocationSelected(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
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
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
                onTap: (_, point) => _onMapTap(point),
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
      ],
    );
  }
}
