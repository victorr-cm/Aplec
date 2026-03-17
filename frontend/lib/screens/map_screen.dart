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
  final TextEditingController _searchController = TextEditingController();
  String _currentStyle = 'Minimal (Light)';

  // Filter state
  String? _selectedLocation;
  final Set<String> _selectedCategories = {};
  DateTimeRange? _selectedDateRange;
  String _dateQuickFilter = '';
  RangeValues _priceRange = const RangeValues(0, 100);
  String _priceType = '';

  // Centro de Barcelona
  static const LatLng _center = LatLng(41.3851, 2.1734);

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
    return Icons.location_on;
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openFilterDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FilterDrawer(
        selectedLocation: _selectedLocation,
        selectedCategories: Set.from(_selectedCategories),
        dateQuickFilter: _dateQuickFilter,
        selectedDateRange: _selectedDateRange,
        priceRange: _priceRange,
        priceType: _priceType,
        onApply: (location, categories, dateQuick, dateRange, priceRange, priceType) {
          setState(() {
            _selectedLocation = location;
            _selectedCategories
              ..clear()
              ..addAll(categories);
            _dateQuickFilter = dateQuick;
            _selectedDateRange = dateRange;
            _priceRange = priceRange;
            _priceType = priceType;
          });
        },
      ),
    );
  }

  bool _hasActiveFilters() {
    return _selectedLocation != null ||
        _selectedCategories.isNotEmpty ||
        _selectedDateRange != null ||
        _priceType.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EventProvider>(
      builder: (context, eventProvider, child) {
        final events = [
          ...eventProvider.eventsToday,
          ...eventProvider.eventsWeekly,
        ];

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
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.title)));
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
                                decoration: const InputDecoration(
                                  hintText: 'Buscar eventos, artistas...',
                                  hintStyle: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 15,
                                  ),
                                  prefixIcon: Icon(Icons.search, color: Colors.grey),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(vertical: 15),
                                ),
                                onChanged: (value) {
                                  // TODO: implement search logic
                                },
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
                                  color: AppColors.primary.withValues(alpha: 0.3),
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
                              icon: const Icon(Icons.layers, color: AppColors.primary, size: 22),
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
                  ],
                ),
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

  Widget _buildActiveFiltersBar() {
    final chips = <Widget>[];

    if (_selectedLocation != null) {
      chips.add(_filterChip(_selectedLocation!, () {
        setState(() => _selectedLocation = null);
      }));
    }
    for (final cat in _selectedCategories) {
      chips.add(_filterChip(cat, () {
        setState(() => _selectedCategories.remove(cat));
      }));
    }
    if (_selectedDateRange != null) {
      final label =
          '${_selectedDateRange!.start.day}/${_selectedDateRange!.start.month} – ${_selectedDateRange!.end.day}/${_selectedDateRange!.end.month}';
      chips.add(_filterChip(label, () {
        setState(() => _selectedDateRange = null);
      }));
    }
    if (_priceType.isNotEmpty) {
      final label = _priceType == 'gratis' ? 'Gratis' : 'De pago';
      chips.add(_filterChip(label, () {
        setState(() => _priceType = '');
      }));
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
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
  final String dateQuickFilter;
  final DateTimeRange? selectedDateRange;
  final RangeValues priceRange;
  final String priceType;
  final void Function(
    String? location,
    Set<String> categories,
    String dateQuick,
    DateTimeRange? dateRange,
    RangeValues priceRange,
    String priceType,
  ) onApply;

  const _FilterDrawer({
    required this.selectedLocation,
    required this.selectedCategories,
    required this.dateQuickFilter,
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
  late DateTimeRange? _dateRange;
  late RangeValues _priceRange;
  late String _priceType;

  static const List<String> _allCategories = [
    'Música',
    'Teatro',
    'Museos/Arte',
    'Literatura',
    'Territori i tradicions',
  ];

  static const List<String> _allLocations = [
    'Barcelona',
    'Girona',
    'Lleida',
    'Tarragona',
    'Manresa',
    'Sabadell',
    'Terrassa',
  ];

  @override
  void initState() {
    super.initState();
    _location = widget.selectedLocation;
    _categories = Set.from(widget.selectedCategories);
    _dateQuick = widget.dateQuickFilter;
    _dateRange = widget.selectedDateRange;
    _priceRange = widget.priceRange;
    _priceType = widget.priceType;
  }

  @override
  Widget build(BuildContext context) {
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
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filtros',
                      style: TextStyle(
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
                          _dateRange = null;
                          _priceRange = const RangeValues(0, 100);
                          _priceType = '';
                        });
                      },
                      child: const Text(
                        'Limpiar todo',
                        style: TextStyle(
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
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
                        _dateRange,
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
                    child: const Text('Aplicar filtros'),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.location_on_outlined, 'Ubicación'),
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
              hint: const Text('Seleccionar ubicación'),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.category_outlined, 'Categoría'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _allCategories.map((cat) {
            final selected = _categories.contains(cat);
            return FilterChip(
              label: Text(cat),
              selected: selected,
              onSelected: (val) {
                setState(() {
                  if (val) {
                    _categories.add(cat);
                  } else {
                    _categories.remove(cat);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.calendar_today_outlined, 'Fecha'),
        const SizedBox(height: 10),
        InkWell(
          onTap: () async {
            final now = DateTime.now();
            final picked = await showDateRangePicker(
              context: context,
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
                _dateRange = picked;
              });
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.date_range, color: Colors.grey[600], size: 20),
                const SizedBox(width: 10),
                Text(
                  _dateRange != null
                      ? '${_formatDate(_dateRange!.start)} – ${_formatDate(_dateRange!.end)}'
                      : 'Seleccionar rango de fechas',
                  style: TextStyle(
                    color: _dateRange != null ? Colors.black87 : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---- Price ----
  Widget _buildPriceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.euro_outlined, 'Precio'),
        const SizedBox(height: 10),
        Row(
          children: [
            _priceToggle('Gratis', 'gratis'),
            const SizedBox(width: 10),
            _priceToggle('De pago', 'pago'),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_priceRange.start.round()} €',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              '${_priceRange.end.round()} €',
              style: const TextStyle(fontWeight: FontWeight.bold),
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
            max: 100,
            divisions: 20,
            labels: RangeLabels(
              '${_priceRange.start.round()} €',
              '${_priceRange.end.round()} €',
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
              _priceRange = const RangeValues(1, 100);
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
