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

  // Centro de Barcelona
  static const LatLng _center = LatLng(41.3851, 2.1734);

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
        final events = [
          ...eventProvider.eventsToday,
          ...eventProvider.eventsWeekly,
        ];

        // Crear marcadores (Pins)
        final markers = events
            .where((e) => e.latitude != null && e.longitude != null)
            .map(
              (e) => Marker(
                point: LatLng(e.latitude!, e.longitude!),
                width: 40,
                height: 40,
                child: GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.title)));
                  },
                  child: const Icon(
                    Icons.location_on,
                    color: AppColors.primary,
                    size: 40,
                  ),
                ),
              ),
            )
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
            options: const MapOptions(
              initialCenter: _center,
              initialZoom: 13.0,
              minZoom: 3.0,
              maxZoom: 18.0,
            ),
            children: [
              TileLayer(
                urlTemplate: _mapStyles[_currentStyle]!,
                userAgentPackageName: 'com.aplec.app',
              ),
              MarkerLayer(markers: markers),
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
