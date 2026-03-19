import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../utils/constants.dart';
import '../providers/event_provider.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  String _currentStyle = 'Minimal (Light)';
  Timer? _debounceTimer;

  // Centro de Barcelona
  static const LatLng _center = LatLng(41.3851, 2.1734);

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
  }

  void _updateEventsInView() {
    if (!mounted) return;

    final bounds = _mapController.camera.visibleBounds;
    print("LOG: Map bounds changed -> S:${bounds.south}, N:${bounds.north}, W:${bounds.west}, E:${bounds.east}");
    
    context.read<EventProvider>().loadMapEvents(
          latMin: bounds.south,
          latMax: bounds.north,
          lonMin: bounds.west,
          lonMax: bounds.east,
        );
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), _updateEventsInView);
  }

  static const Map<String, IconData> _categoryKeywords = {
    'música': Icons.music_note,
    'musica': Icons.music_note,
    'concert': Icons.music_note,
    'teatre': Icons.theater_comedy,
    'teatro': Icons.theater_comedy,
    'espectacle': Icons.theater_comedy,
    'divulgacio': Icons.lightbulb,
    'divulgació': Icons.lightbulb,
    'tradicional': Icons.festival,
  };

  IconData _getIconForCategory(String category) {
    final lowerCat = category.toLowerCase();

    for (final entry in _categoryKeywords.entries) {
      if (lowerCat.contains(entry.key)) {
        return entry.value;
      }
    }

    return Icons.location_on; // Default
  }

  // Estilos limpios sin etiquetas de texto (No Labels)
  final Map<String, String> _mapStyles = {
    'Minimal (Light)':
        'https://{s}.basemaps.cartocdn.com/light_nolabels/{z}/{x}/{y}{r}.png',
    'Minimal (Dark)':
        'https://{s}.basemaps.cartocdn.com/dark_nolabels/{z}/{x}/{y}{r}.png',
    'Voyager (Clean)':
        'https://{s}.basemaps.cartocdn.com/rastertiles/voyager_nolabels/{z}/{x}/{y}{r}.png',
    'Satellite':
        'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
    'Standard (OSM)': 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  };

  @override
  Widget build(BuildContext context) {
    return Consumer<EventProvider>(
      builder: (context, eventProvider, child) {
        final events = eventProvider.mapEvents;

        // Crear marcadores (Pins)
        final markers = events
            .where((e) => e.latitude != null && e.longitude != null)
            .map((e) {
              final iconData = _getIconForCategory(e.category);
              return Marker(
                point: LatLng(e.latitude!, e.longitude!),
                width: 45,
                height: 45,
                child: GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.title)));
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(iconData, color: Colors.white, size: 24),
                  ),
                ),
              );
            })
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              AppStrings.tabMapa,
              style: TextStyle(color: AppColors.primary),
            ),
            actions: [
              // Selector de estilo en el AppBar
              PopupMenuButton<String>(
                icon: const Icon(Icons.layers, color: AppColors.primary),
                onSelected: (String style) {
                  setState(() {
                    _currentStyle = style;
                  });
                },
                itemBuilder: (BuildContext context) {
                  return _mapStyles.keys.map((String style) {
                    return PopupMenuItem<String>(
                      value: style,
                      child: Text(style),
                    );
                  }).toList();
                },
              ),
            ],
          ),
          body: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 13.0,
              minZoom: 3.0,
              maxZoom: 18.0,
              onMapReady: _updateEventsInView,
              onPositionChanged: _onPositionChanged,
            ),
            children: [
              TileLayer(
                urlTemplate: _mapStyles[_currentStyle]!,
                userAgentPackageName: 'com.aplec.app',
              ),
              MarkerLayer(markers: markers),
              if (eventProvider.isLoading)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.primary,
            onPressed: () {
              _mapController.move(_center, 13.0);
            },
            child: const Icon(Icons.my_location, color: Colors.white),
          ),
        );
      },
    );
  }
}
