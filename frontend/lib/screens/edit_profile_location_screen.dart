import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/geocoding_service.dart';
import '../utils/constants.dart';
import '../gen_l10n/app_localizations.dart';

class EditProfileLocationScreen extends StatefulWidget {
  final GeocodingService? geocodingService;

  const EditProfileLocationScreen({super.key, this.geocodingService});

  @override
  State<EditProfileLocationScreen> createState() =>
      _EditProfileLocationScreenState();
}

class _EditProfileLocationScreenState extends State<EditProfileLocationScreen> {
  final _addressController = TextEditingController();
  late final GeocodingService _geocodingService;
  final _mapController = MapController();

  LatLng _currentLocation = const LatLng(
    41.3851,
    2.1734,
  ); // Default to Barcelona
  bool _isSaving = false;
  bool _isSearching = false;
  bool _isReverseGeocoding = false;
  List<GeocodingResult> _searchResults = [];
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _geocodingService = widget.geocodingService ?? GeocodingService();
    final user = context.read<AuthProvider>().currentUser;
    if (user?.locationLat != null && user?.locationLon != null) {
      _currentLocation = LatLng(user!.locationLat!, user.locationLon!);
    }
    _addressController.text = user?.locationText ?? '';
  }

  @override
  void dispose() {
    _addressController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  bool _hasChanges() {
    final user = context.read<AuthProvider>().currentUser;
    final originalLat = user?.locationLat;
    final originalLon = user?.locationLon;
    final originalText = user?.locationText ?? '';

    final currentLat = _currentLocation.latitude;
    final currentLon = _currentLocation.longitude;
    final currentText = _addressController.text.trim();

    final latLonChanged = (originalLat == null || originalLon == null)
        ? true
        : (originalLat - currentLat).abs() > 0.0001 ||
              (originalLon - currentLon).abs() > 0.0001;

    final textChanged = currentText != originalText;

    return latLonChanged || textChanged;
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges()) return true;

    final l10n = AppLocalizations.of(context)!;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          l10n.descartarCanvisTitol,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          l10n.descartarCanvisMissatge,
          style: const TextStyle(fontFamily: 'Outfit'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.continuaEditant),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.surt),
          ),
        ],
      ),
    );

    return discard ?? false;
  }

  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      if (query.trim().length < 3) {
        setState(() {
          _searchResults = [];
        });
        return;
      }

      setState(() {
        _isSearching = true;
      });

      try {
        final results = await _geocodingService.searchAddress(query);
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      } catch (_) {
        setState(() {
          _isSearching = false;
        });
      }
    });
  }

  void _selectSearchResult(GeocodingResult result) {
    setState(() {
      _currentLocation = result.location;
      _addressController.text = result.address;
      _searchResults = [];
      FocusScope.of(context).unfocus();
    });
    _mapController.move(result.location, 15.0);
  }

  Future<void> _handleMapTap(LatLng point) async {
    setState(() {
      _currentLocation = point;
      _isReverseGeocoding = true;
    });

    try {
      final result = await _geocodingService.reverseGeocode(point);
      if (result != null && mounted) {
        setState(() {
          _addressController.text = result.address;
        });
      }
    } catch (_) {
      // Ignored, text field remains
    } finally {
      if (mounted) {
        setState(() {
          _isReverseGeocoding = false;
        });
      }
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;

    // Round to 6 decimal places — backend DecimalField(max_digits=9, decimal_places=6)
    // rejects values with more than 9 total digits.
    final double lat = double.parse(
      _currentLocation.latitude.toStringAsFixed(6),
    );
    final double lon = double.parse(
      _currentLocation.longitude.toStringAsFixed(6),
    );
    final String locationText = _addressController.text.trim();

    // Capture context-dependent objects before async gaps
    final authProvider = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      _isSaving = true;
    });

    try {
      final result = await authProvider.updateProfile(
        locationText: locationText,
        locationLat: lat,
        locationLon: lon,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              l10n.perfilActualitzat,
              style: const TextStyle(fontFamily: 'Outfit'),
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        navigator.pop();
      } else {
        setState(() {
          _isSaving = false;
        });
        messenger.showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? l10n.errorDesarCanvis),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      setState(() {
        _isSaving = false;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.errorDesarCanvis),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: !_hasChanges(),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          nav.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            l10n.seccioUbicacio,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: Colors.black87,
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      controller: _addressController,
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: l10n.cercaAdrecaHint,
                        hintStyle: const TextStyle(fontFamily: 'Outfit'),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _isReverseGeocoding
                            ? const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                      ),
                      style: const TextStyle(fontFamily: 'Outfit'),
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _currentLocation,
                            initialZoom: 13.0,
                            onTap: (tapPosition, point) => _handleMapTap(point),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
                              userAgentPackageName: 'com.aplec.app',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: _currentLocation,
                                  width: 44,
                                  height: 44,
                                  child: const Icon(
                                    Icons.location_on,
                                    color: AppColors.primary,
                                    size: 44,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Positioned(
                          bottom: 16,
                          left: 16,
                          right: 16,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.1,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  l10n.toqueuMapaUbicacio,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _isSaving ? null : _save,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 4,
                                  ),
                                  child: _isSaving
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          l10n.desaCanvis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            fontFamily: 'Outfit',
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_searchResults.isNotEmpty)
                Positioned(
                  top: 80,
                  left: 16,
                  right: 16,
                  child: Container(
                    constraints: const BoxConstraints(maxHeight: 250),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _searchResults.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = _searchResults[index];
                          return ListTile(
                            leading: const Icon(
                              Icons.location_on,
                              color: AppColors.primary,
                            ),
                            title: Text(
                              item.name,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              item.address,
                              style: const TextStyle(fontFamily: 'Outfit'),
                            ),
                            onTap: () => _selectSearchResult(item),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              if (_isSearching)
                Positioned(
                  top: 80,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
