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

  // Centro de Barcelona
  final LatLng _center = const LatLng(41.3851, 2.1734);

  @override
  Widget build(BuildContext context) {
    return Consumer<EventProvider>(
      builder: (context, eventProvider, child) {
        final events = [
          ...eventProvider.eventsToday,
          ...eventProvider.eventsWeekly,
        ];

        // Crear marcadores solo para eventos con coordenadas
        final markers = events
            .where((e) => e.latitude != null && e.longitude != null)
            .map(
              (e) => Marker(
                point: LatLng(e.latitude!, e.longitude!),
                width: 40,
                height: 40,
                child: const Icon(
                  Icons.location_on,
                  color: AppColors.primary,
                  size: 40,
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
          ),
          body: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 13.0,
              minZoom: 3.0,
              maxZoom: 18.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.aplec',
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
