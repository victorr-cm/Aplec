import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../gen_l10n/app_localizations.dart';
import '../utils/category_utils.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../utils/constants.dart';
import '../providers/event_provider.dart';
import '../models/event_model.dart';
import '../screens/event_detail_screen.dart';
import 'package:geolocator/geolocator.dart';

// Opciones de zona: [tipo_filtro, valor_en_bd, coordenadas_mapa]
// NOTA: el campo 'comarca' en la BD no está poblado en los datos externos.
// El campo 'ciudad' tiene valores reales (en minúsculas: barcelona, girona, etc.)
// por eso usamos 'ciudad' con icontains para todas las zonas.
const Map<String, List<dynamic>> kLocationOptions = {
  'Barcelona': ['ciudad', 'barcelona', LatLng(41.3851, 2.1734)],
  'Girona': ['ciudad', 'girona', LatLng(41.9794, 2.8214)],
  'Lleida': ['ciudad', 'lleida', LatLng(41.6167, 0.6222)],
  'Tarragona': ['ciudad', 'tarragona', LatLng(41.1189, 1.2445)],
};

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  String _currentStyle = 'Minimal (Light)';
  Timer? _debounce;
  Timer? _debounceTimer;

  // Filter state
  String? _selectedLocation;
  final Set<String> _selectedCategories = {};
  DateTime? _selectedDate;
  DateTimeRange? _selectedDateRange;
  String _dateQuickFilter = '';
  RangeValues _priceRange = const RangeValues(0, 200);
  String _priceType = '';
  String _searchQuery = '';

  // User location state
  LatLng? _userLocation;
  StreamSubscription<Position>? _positionStreamSubscription;

  List<EventModel> _searchResults = [];
  bool _isSearching = false;

  // Centro de Barcelona
  static const LatLng _center = LatLng(41.3851, 2.1734);

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    _debounceTimer?.cancel();
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchCategories();
      _initLocationService();
      _updateEventsInView();
    });
  }

  Future<void> _fetchCategories() async {
    final eventProvider = Provider.of<EventProvider>(context, listen: false);
    await eventProvider.fetchCategories();
  }

  Future<void> _initLocationService() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      return;
    }

    if (permission == LocationPermission.deniedForever) return;

    try {
      final position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
        });
        _mapController.move(_userLocation!, 15.0);
      }
    } catch (e) {
      debugPrint('Error getting initial position: $e');
    }

    _positionStreamSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
          ),
        ).listen((Position position) {
          if (mounted) {
            setState(() {
              _userLocation = LatLng(position.latitude, position.longitude);
            });
          }
        });
  }

  void _updateEventsInView() {
    if (!mounted) return;

    final bounds = _mapController.camera.visibleBounds;
    if (kDebugMode) {
      debugPrint(
        'LOG: Map bounds changed -> S:${bounds.south}, N:${bounds.north}, W:${bounds.west}, E:${bounds.east}',
      );
    }

    _fetchMapEventsWithCurrentFilters(bounds);
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(
      const Duration(milliseconds: 500),
      _updateEventsInView,
    );
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });

    if (_debounce?.isActive ?? false) _debounce!.cancel();

    if (value.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      _applyFiltersToProvider();
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 500), () async {
      setState(() {
        _isSearching = true;
      });

      _applyFiltersToProvider();

      try {
        final eventProvider = Provider.of<EventProvider>(
          context,
          listen: false,
        );
        final results = await eventProvider.searchEvents(value);
        if (mounted) {
          setState(() {
            _searchResults = results;
            _isSearching = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _searchResults = [];
            _isSearching = false;
          });
        }
      }
    });
  }

  static const Map<String, IconData> _categoryKeywords = {
    'música': Icons.music_note,
    'teatre': Icons.theater_comedy,
    'dansa': Icons.directions_run_rounded,
    'cinema': Icons.movie_rounded,
    'exposicions': Icons.panorama_rounded,
    'museus': Icons.account_balance_rounded,
    'literatura': Icons.menu_book_rounded,
    'tradicions': Icons.festival_rounded,
    'infantil': Icons.child_care_rounded,
    'gastronomia': Icons.restaurant_rounded,
    'esports': Icons.sports_soccer_rounded,
    'natura': Icons.park_rounded,
    'altres': Icons.location_on_rounded,
  };

  IconData _getIconForCategory(String category) {
    if (category.isEmpty) return Icons.location_on_rounded;
    final lowerCat = category.toLowerCase();
    for (final entry in _categoryKeywords.entries) {
      if (lowerCat.contains(entry.key)) {
        return entry.value;
      }
    }
    return Icons.location_on_rounded;
  }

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

  void _openFilterDrawer() {
    final availableCategories = Provider.of<EventProvider>(
      context,
      listen: false,
    ).categories;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FilterDrawer(
        selectedLocation: _selectedLocation,
        selectedCategories: _selectedCategories,
        availableCategories: availableCategories,
        dateQuickFilter: _dateQuickFilter,
        selectedDate: _selectedDate,
        selectedDateRange: _selectedDateRange,
        priceRange: _priceRange,
        priceType: _priceType,
        onApply: (loc, cats, dateQuick, singleDate, dateRange, pRange, pType) {
          setState(() {
            _selectedLocation = loc;
            _selectedCategories
              ..clear()
              ..addAll(cats);
            _dateQuickFilter = dateQuick;
            _selectedDate = singleDate;
            _selectedDateRange = dateRange;
            _priceRange = pRange;
            _priceType = pType;
          });

          _applyFiltersToProvider();
        },
      ),
    );
  }

  void _applyFiltersToProvider() {
    if (!mounted) return;

    if (_selectedLocation != null &&
        kLocationOptions.containsKey(_selectedLocation)) {
      final option = kLocationOptions[_selectedLocation]!;
      final LatLng targetCoords = option[2] as LatLng;
      // Mover la cámara al centro de la zona seleccionada
      _mapController.move(targetCoords, 12.0);
    }
    // Siempre lanzar el fetch de forma explícita con los filtros actuales.
    // Cuando hay comarca/ciudad el bbox no se envía (ver _fetchMapEventsWithCurrentFilters),
    // así que no hay riesgo de que el AND bbox+comarca devuelva 0 resultados.
    final bounds = _mapController.camera.visibleBounds;
    _fetchMapEventsWithCurrentFilters(bounds);
  }

  void _fetchMapEventsWithCurrentFilters(LatLngBounds bounds) {
    final eventProvider = Provider.of<EventProvider>(context, listen: false);

    // Resolve selected category names to real backend IDs
    final availableCategories = eventProvider.categories;
    final List<int> catIds = [];
    for (final cat in _selectedCategories) {
      final match = availableCategories.firstWhere(
        (c) => (c['nombre'] ?? '').toString() == cat,
        orElse: () => {},
      );
      final id = match['id'];
      if (id != null) catIds.add(id as int);
    }

    String? ciudadParam;
    String? comarcaParam;
    if (_selectedLocation != null &&
        kLocationOptions.containsKey(_selectedLocation)) {
      final option = kLocationOptions[_selectedLocation]!;
      final type = option[0] as String;
      final value = option[1] as String;
      if (type == 'comarca') {
        comarcaParam = value;
      } else {
        ciudadParam = value;
      }
    }

    // precio_max: solo enviar si el slider no está al máximo (200)
    final double? precioMax =
        (_priceType == 'gratis' || _priceRange.end >= 200.0)
        ? null
        : _priceRange.end;

    // Siempre filtrar desde hoy si el usuario no ha elegido fecha de inicio.
    final today = DateTime.now();
    final defaultFechaDesde = DateTime(today.year, today.month, today.day);
    final fechaDesde =
        _selectedDate ?? _selectedDateRange?.start ?? defaultFechaDesde;
    final fechaHasta = _selectedDate ?? _selectedDateRange?.end;
    final bool hasLocationFilter = comarcaParam != null || ciudadParam != null;

    eventProvider.loadMapEvents(
      latMin: hasLocationFilter ? null : bounds.south,
      latMax: hasLocationFilter ? null : bounds.north,
      lonMin: hasLocationFilter ? null : bounds.west,
      lonMax: hasLocationFilter ? null : bounds.east,
      ciudad: ciudadParam,
      comarca: comarcaParam,
      categorias: catIds.isNotEmpty ? catIds : null,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
      precioMax: precioMax,
      esGratuito: _priceType == 'gratis'
          ? true
          : (_priceType == 'pago' ? false : null),
      search: _searchQuery.isNotEmpty ? _searchQuery : null,
    );
  }

  bool _hasActiveFilters() {
    return _selectedLocation != null ||
        _selectedCategories.isNotEmpty ||
        _selectedDate != null ||
        _selectedDateRange != null ||
        _priceType.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // required by AutomaticKeepAliveClientMixin
    return Consumer<EventProvider>(
      builder: (context, eventProvider, child) {
        final events = eventProvider.mapEvents;

        final markers = events
            .where((e) => e.latitude != null && e.longitude != null)
            .map((e) {
              final iconData = _getIconForCategory(e.category);
              return Marker(
                point: LatLng(e.latitude!, e.longitude!),
                width: 45,
                height: 45,
                child: GestureDetector(
                  onTap: () async {
                    // Mostrar un diálogo de carga opcional o simplemente hacer la petición
                    final fullEvent = await eventProvider.getEventById(e.id);
                    if (context.mounted) {
                      if (fullEvent != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EventDetailScreen(
                              event: fullEvent,
                              isPrivate: fullEvent.isPrivate,
                            ),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              AppLocalizations.of(
                                context,
                              )!.noPodenCarregarDetalls,
                            ),
                          ),
                        );
                      }
                    }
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
          body: Stack(
            children: [
              // Map layer
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _center,
                  initialZoom: 13.0,
                  minZoom: 3.0,
                  maxZoom: 18.0,
                  onPositionChanged: _onPositionChanged,
                ),
                children: [
                  TileLayer(
                    urlTemplate: _mapStyles[_currentStyle]!,
                    userAgentPackageName: 'com.aplec.app',
                  ),
                  MarkerClusterLayerWidget(
                    options: MarkerClusterLayerOptions(
                      maxClusterRadius: 45,
                      size: const Size(40, 40),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(50),
                      maxZoom: 15,
                      markers: markers,
                      builder: (context, groupedMarkers) {
                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              groupedMarkers.length.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_userLocation != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _userLocation!,
                          width: 25,
                          height: 25,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),

              // Search bar + filter overlay on top of the map
              SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    // Search bar + filter + layers row
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          // Search bar
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: AppLocalizations.of(
                                    context,
                                  )!.cercaHintText,
                                  hintStyle: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 15,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.search,
                                    color: Colors.grey,
                                  ),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(
                                            Icons.close,
                                            color: Colors.grey,
                                          ),
                                          onPressed: () {
                                            _searchController.clear();
                                            _onSearchChanged('');
                                            FocusScope.of(context).unfocus();
                                          },
                                        )
                                      : null,
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                ),
                                onChanged: _onSearchChanged,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Filter button
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.tune_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                              onPressed: _openFilterDrawer,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Map style button
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.layers,
                                color: AppColors.primary,
                                size: 22,
                              ),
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
                          ),
                        ],
                      ),
                    ),

                    // Active filter chips
                    if (_hasActiveFilters()) _buildActiveFiltersBar(),

                    // Live search suggestions dropdown
                    if (_searchQuery.isNotEmpty)
                      _buildSearchSuggestions(), // <-- MODIFICADO: Ya no necesita pasar el provider
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.primary,
            onPressed: () {
              if (_userLocation != null) {
                _mapController.move(_userLocation!, 15.0);
              } else {
                _mapController.move(_center, 13.0);
              }
            },
            child: const Icon(Icons.my_location, color: Colors.white),
          ),
        );
      },
    );
  }

  // <-- AÑADIDO/MODIFICADO: Lógica del Dropdown migrada a resultados del Backend
  Widget _buildSearchSuggestions() {
    if (_searchQuery.isEmpty) return const SizedBox.shrink();

    // Estado 1: Cargando la petición del backend
    if (_isSearching) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      );
    }

    // Estado 2: No hay resultados en el backend
    if (_searchResults.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Text(
              AppLocalizations.of(context)!.noEventsTrobats,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ),
      );
    }

    // Estado 3: Mostrar resultados del backend
    final suggestions = _searchResults.take(5).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 250),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: suggestions.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final event = suggestions[index];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: event.imageUrl.isNotEmpty
                    ? Image.network(
                        event.imageUrl,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 40,
                          height: 40,
                          color: Colors.grey[200],
                        ),
                      )
                    : Container(width: 40, height: 40, color: Colors.grey[200]),
              ),
              title: Text(
                event.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${event.location} • ${event.date}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () {
                // Centrar el mapa en el evento seleccionado (igual que lo que tenías)
                if (event.latitude != null && event.longitude != null) {
                  _mapController.move(
                    LatLng(event.latitude!, event.longitude!),
                    15.0,
                  );
                }
                FocusScope.of(context).unfocus(); // Cerrar teclado
                setState(() {
                  _searchController.text = event.title;
                  _searchQuery = ''; // Ocultar dropdown
                });
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildActiveFiltersBar() {
    final chips = <Widget>[];

    if (_selectedLocation != null) {
      chips.add(
        _filterChip(_selectedLocation!, () {
          setState(() => _selectedLocation = null);
          _applyFiltersToProvider();
        }),
      );
    }
    for (final cat in _selectedCategories) {
      chips.add(
        _filterChip(cat, () {
          setState(() => _selectedCategories.remove(cat));
          _applyFiltersToProvider();
        }),
      );
    }
    if (_selectedDate != null) {
      final label =
          '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}';
      chips.add(
        _filterChip(label, () {
          setState(() => _selectedDate = null);
          _applyFiltersToProvider();
        }),
      );
    }
    if (_selectedDateRange != null) {
      final label =
          '${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month} – ${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}';
      chips.add(
        _filterChip(label, () {
          setState(() => _selectedDateRange = null);
          _applyFiltersToProvider();
        }),
      );
    }
    if (_priceType.isNotEmpty) {
      final l10n = AppLocalizations.of(context)!;
      final label = _priceType == 'gratis' ? l10n.gratuit : l10n.dePagament;
      chips.add(
        _filterChip(label, () {
          setState(() {
            _priceType = '';
            // Bug fix: resetear el slider también, si no se envía precio_max=0
            // al backend que excluye todos los eventos con precio null.
            _priceRange = const RangeValues(0, 200);
          });
          _applyFiltersToProvider();
        }),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: chips,
        ),
      ),
    );
  }

  Widget _filterChip(String label, VoidCallback onRemove) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Chip(
        label: Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.white),
        ),
        backgroundColor: AppColors.primary,
        deleteIcon: const Icon(Icons.close, size: 16, color: Colors.white),
        onDeleted: onRemove,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Filter Drawer (slides up as a bottom sheet)
// ---------------------------------------------------------------------------
class _FilterDrawer extends StatefulWidget {
  final String? selectedLocation;
  final Set<String> selectedCategories;
  final List<Map<String, dynamic>> availableCategories;
  final String dateQuickFilter;
  final DateTime? selectedDate;
  final DateTimeRange? selectedDateRange;
  final RangeValues priceRange;
  final String priceType;
  final void Function(
    String? location,
    Set<String> categories,
    String dateQuick,
    DateTime? singleDate,
    DateTimeRange? dateRange,
    RangeValues priceRange,
    String priceType,
  )
  onApply;

  const _FilterDrawer({
    required this.selectedLocation,
    required this.selectedCategories,
    required this.availableCategories,
    required this.dateQuickFilter,
    required this.selectedDate,
    required this.selectedDateRange,
    required this.priceRange,
    required this.priceType,
    required this.onApply,
  });

  @override
  State<_FilterDrawer> createState() => _FilterDrawerState();
}

class _FilterDrawerState extends State<_FilterDrawer> {
  late String? _location;
  late Set<String> _categories;
  late String _dateQuick;
  late DateTime? _startDate;
  late DateTime? _endDate;
  late RangeValues _priceRange;
  late String _priceType;

  static final List<String> _allLocations = kLocationOptions.keys.toList();

  @override
  void initState() {
    super.initState();
    _location = widget.selectedLocation;
    _categories = Set.from(widget.selectedCategories);
    _dateQuick = widget.dateQuickFilter;
    _startDate = widget.selectedDate ?? widget.selectedDateRange?.start;
    _endDate = widget.selectedDateRange?.end ?? widget.selectedDate;
    _priceRange = widget.priceRange;
    _priceType = widget.priceType;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            children: [
              // Drag handle
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.filtres,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _location = null;
                          _categories.clear();
                          _dateQuick = '';
                          _startDate = null;
                          _endDate = null;
                          _priceRange = const RangeValues(0, 200);
                          _priceType = '';
                        });
                      },
                      child: Text(
                        l10n.netejaFiltres,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Filter sections
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  children: [
                    _buildLocationSection(),
                    const SizedBox(height: 24),
                    _buildCategorySection(),
                    const SizedBox(height: 24),
                    _buildDateSection(),
                    const SizedBox(height: 24),
                    _buildPriceSection(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
              // Apply button
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.onApply(
                        _location,
                        _categories,
                        _dateQuick,
                        _startDate,
                        _endDate != null &&
                                _startDate != null &&
                                _endDate != _startDate
                            ? DateTimeRange(start: _startDate!, end: _endDate!)
                            : null,
                        _priceRange,
                        _priceType,
                      );
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    child: Text(l10n.aplicaFiltres),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---- Location ----
  Widget _buildLocationSection() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.location_on_outlined, l10n.ubicacioLabel),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _location,
              isExpanded: true,
              hint: Text(l10n.seleccionaUbicacio),
              icon: const Icon(Icons.keyboard_arrow_down),
              borderRadius: BorderRadius.circular(12),
              items: _allLocations.map((loc) {
                return DropdownMenuItem(value: loc, child: Text(loc));
              }).toList(),
              onChanged: (value) => setState(() => _location = value),
            ),
          ),
        ),
      ],
    );
  }

  // ---- Category ----
  Widget _buildCategorySection() {
    final l10n = AppLocalizations.of(context)!;
    final cats = widget.availableCategories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.category_outlined, l10n.categoriaLabel),
        const SizedBox(height: 10),
        if (cats.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: cats.map((catMap) {
              final catName = (catMap['nombre'] ?? '').toString();
              final selected = _categories.contains(catName);
              final displayName = translateCategoryName(
                catName,
                Localizations.localeOf(context).languageCode,
              );
              return FilterChip(
                label: Text(displayName),
                selected: selected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _categories.add(catName);
                    } else {
                      _categories.remove(catName);
                    }
                  });
                },
                selectedColor: AppColors.primary.withValues(alpha: 0.2),
                checkmarkColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: selected ? AppColors.primary : Colors.black87,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: selected ? AppColors.primary : Colors.grey[300]!,
                  ),
                ),
                backgroundColor: Colors.white,
              );
            }).toList(),
          ),
      ],
    );
  }

  // ---- Date ----
  Widget _buildDateSection() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.calendar_today_outlined, l10n.data),
        const SizedBox(height: 10),
        Row(
          children: [
            // Start date box
            Expanded(
              child: InkWell(
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _startDate ?? now,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.light(
                            primary: AppColors.primary,
                            onPrimary: Colors.white,
                            surface: Colors.white,
                            onSurface: Colors.black,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (picked != null) {
                    setState(() {
                      _startDate = picked;
                      // If end date is before start date, update it
                      if (_endDate != null && _endDate!.isBefore(_startDate!)) {
                        _endDate = _startDate;
                      }
                    });
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _startDate != null
                              ? _formatDate(_startDate!)
                              : AppLocalizations.of(context)!.iniciData,
                          style: TextStyle(
                            color: _startDate != null
                                ? Colors.black87
                                : Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Dash separator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '—',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // End date box
            Expanded(
              child: InkWell(
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _endDate ?? _startDate ?? now,
                    firstDate: _startDate ?? now,
                    lastDate: now.add(const Duration(days: 365)),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.light(
                            primary: AppColors.primary,
                            onPrimary: Colors.white,
                            surface: Colors.white,
                            onSurface: Colors.black,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (picked != null) {
                    setState(() {
                      _endDate = picked;
                    });
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _endDate != null
                              ? _formatDate(_endDate!)
                              : AppLocalizations.of(context)!.finalData,
                          style: TextStyle(
                            color: _endDate != null
                                ? Colors.black87
                                : Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---- Price ----
  Widget _buildPriceSection() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.euro_outlined, l10n.preuLabel),
        const SizedBox(height: 10),
        Row(
          children: [
            _priceToggle(l10n.gratuit, 'gratis'),
            const SizedBox(width: 10),
            _priceToggle(l10n.dePagament, 'pago'),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_priceRange.start.round()} €',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            Text(
              '${_priceRange.end.round()} €',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: Colors.grey[200],
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withValues(alpha: 0.15),
            rangeThumbShape: const RoundRangeSliderThumbShape(
              enabledThumbRadius: 10,
            ),
          ),
          child: RangeSlider(
            values: _priceRange,
            min: 0,
            max: 200,
            divisions: 40,
            labels: RangeLabels(
              '${_priceRange.start.round()} €',
              _priceRange.end >= 200
                  ? AppLocalizations.of(context)!.maxAbreviatura
                  : '${_priceRange.end.round()} €',
            ),
            onChanged: (values) {
              setState(() {
                _priceRange = values;
                _priceType = '';
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _priceToggle(String label, String value) {
    final selected = _priceType == value;
    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            _priceType = selected ? '' : value;
            if (_priceType == 'gratis') {
              _priceRange = const RangeValues(0, 0);
            } else if (_priceType == 'pago') {
              _priceRange = const RangeValues(1, 200);
            }
          });
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? AppColors.primary : Colors.white,
          foregroundColor: selected ? Colors.white : Colors.black87,
          side: BorderSide(
            color: selected ? AppColors.primary : Colors.grey[300]!,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }

  // ---- Helpers ----
  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            fontFamily: 'Outfit',
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
