import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/event_provider.dart';
import '../providers/chat_provider.dart';
import '../utils/constants.dart';
import '../models/event_model.dart';
import '../widgets/notification_bell.dart';
import '../gen_l10n/app_localizations.dart';
import '../utils/category_utils.dart';
import 'event_detail_screen.dart';
import 'create_private_event_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

const Map<String, List<String>> kHomeLocationOptions = {
  'Barcelona': ['ciudad', 'barcelona'],
  'Girona': ['ciudad', 'girona'],
  'Lleida': ['ciudad', 'lleida'],
  'Tarragona': ['ciudad', 'tarragona'],
};

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';
  List<EventModel> _searchResults = [];
  bool _isSearching = false;

  // Filter state
  String? _selectedLocation;
  DateTime? _selectedDate;
  DateTimeRange? _selectedDateRange;
  String _dateQuickFilter = '';
  RangeValues _priceRange = const RangeValues(0, 200);
  String _priceType = '';

  bool _hasActiveFilters() {
    return _selectedLocation != null ||
        _selectedDate != null ||
        _selectedDateRange != null ||
        _priceType.isNotEmpty;
  }

  void _applyFiltersToProvider() {
    String? ciudadParam;
    String? comarcaParam;
    if (_selectedLocation != null &&
        kHomeLocationOptions.containsKey(_selectedLocation)) {
      final option = kHomeLocationOptions[_selectedLocation]!;
      if (option[0] == 'comarca') {
        comarcaParam = option[1];
      } else {
        ciudadParam = option[1];
      }
    }

    final double? precioMax =
        (_priceType == 'gratis' || _priceRange.end >= 200.0)
        ? null
        : _priceRange.end;

    final today = DateTime.now();
    final defaultFechaDesde = DateTime(today.year, today.month, today.day);
    final fechaDesde =
        _selectedDate ?? _selectedDateRange?.start ?? defaultFechaDesde;
    final fechaHasta = _selectedDate ?? _selectedDateRange?.end;

    context.read<EventProvider>().loadCategoriesAndEvents(
      ciudad: ciudadParam,
      comarca: comarcaParam,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
      precioMax: precioMax,
      esGratuito: _priceType == 'gratis'
          ? true
          : (_priceType == 'pago' ? false : null),
    );
  }

  void _openFilterDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _HomeFilterDrawer(
        selectedLocation: _selectedLocation,
        dateQuickFilter: _dateQuickFilter,
        selectedDate: _selectedDate,
        selectedDateRange: _selectedDateRange,
        priceRange: _priceRange,
        priceType: _priceType,
        onApply: (loc, dateQuick, singleDate, dateRange, pRange, pType) {
          setState(() {
            _selectedLocation = loc;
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

  bool _isVirtual(String? modalidad) {
    final normalized = (modalidad ?? '').toLowerCase();
    return normalized.contains('virtual') ||
        normalized.contains('no presencial') ||
        normalized.contains('en linea') ||
        normalized.contains('en línia') ||
        normalized.contains('online') ||
        normalized.contains('digital');
  }

  bool _hasWildcardDate(EventModel event) {
    final start = DateTime.tryParse(event.date);
    final end = DateTime.tryParse(event.endDate ?? '');
    return (start?.year == 9999) || (end?.year == 9999);
  }

  String _eventDateLabel(EventModel event) {
    final hideDates =
        event.hideDates || event.isPermanent || _hasWildcardDate(event);
    if (!hideDates) return event.date;
    return _isVirtual(event.modality) ? 'Actividad Virtual' : 'Permanent';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EventProvider>().loadRecommendedEvents();
      context.read<EventProvider>().loadCategoriesAndEvents();
      context.read<EventProvider>().loadEvents().then((_) {
        // Load unread counts for visible events
        final chatProvider = context.read<ChatProvider>();
        final events =
            context.read<EventProvider>().eventsToday +
            context.read<EventProvider>().eventsWeekly;
        for (final event in events) {
          chatProvider.loadUnreadCount(int.parse(event.id));
        }
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _navigateToDetail(EventModel event) async {
    final eventProvider = context.read<EventProvider>();
    final fullEvent = await eventProvider.getEventById(event.id);
    if (!mounted) return;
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
          content: Text(AppLocalizations.of(context)!.noPodenCarregarDetalls),
        ),
      );
    }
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
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      setState(() => _isSearching = true);
      try {
        final results = await context.read<EventProvider>().searchEvents(value);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => CreatePrivateEventScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          AppLocalizations.of(context)!.crearEsdeveniment,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Consumer<EventProvider>(
          builder: (context, provider, _) {
            return _buildContent(provider);
          },
        ),
      ),
    );
  }

  Widget _buildContent(EventProvider provider) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          _buildSearchBar(l10n),
          if (_searchQuery.isEmpty) ...[
            if (!_hasActiveFilters()) ...[
              _buildSectionTitle(l10n.recomanatsPerATu),
              _buildRecommendedSection(provider),
              const SizedBox(height: 8),
            ],
            if (provider.isLoadingCategories)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (provider.categories.isEmpty &&
                !provider.isLoadingCategories)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Text(
                  l10n.noCategoriesDisponibles,
                  style: const TextStyle(color: Colors.grey),
                ),
              )
            else
              ...provider.categories.map((cat) {
                final id = cat['id'] as int?;
                final rawName =
                    cat['nombre'] as String? ?? cat['name'] as String? ?? '';
                if (id == null) return const SizedBox.shrink();
                final events = provider.eventsByCategory[id] ?? [];
                if (events.isEmpty) return const SizedBox.shrink();
                final name = translateCategoryName(
                  rawName,
                  Localizations.localeOf(context).languageCode,
                );
                return _buildCategorySection(name, events);
              }),
            const SizedBox(height: 80),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(1, 20, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/logo.png',
            height: 56,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Text(
              AppStrings.appTitle,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
                letterSpacing: -1,
                fontFamily: 'Outfit',
              ),
            ),
          ),
          const NotificationBell(),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 22,
          fontFamily: 'Outfit',
        ),
      ),
    );
  }

  Widget _buildRecommendedSection(EventProvider provider) {
    if (provider.isLoadingRecommended) {
      return SizedBox(
        height: 200,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(left: 20),
          itemCount: 3,
          itemBuilder: (context, index) => Container(
            width: 160,
            margin: const EdgeInsets.only(right: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.grey[200],
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2,
              ),
            ),
          ),
        ),
      );
    }

    if (provider.recommendedEvents.isEmpty) {
      final l10n = AppLocalizations.of(context)!;
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primary.withValues(alpha: 0.12),
              AppColors.primary.withValues(alpha: 0.04),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.18),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.aviatDisponible,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.primary,
                      fontFamily: 'Outfit',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.recomanacionsPersonalitzades,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                      fontFamily: 'Outfit',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return _buildHorizontalList(provider.recommendedEvents);
  }

  /// Secció horitzontal per a una categoria
  Widget _buildCategorySection(String categoryName, List<EventModel> events) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: 6,
          ),
          child: Text(
            categoryName,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 20,
              fontFamily: 'Outfit',
            ),
          ),
        ),
        _buildHorizontalList(events),
      ],
    );
  }

  Widget _buildSearchBar(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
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
                      hintText: l10n.cercaHintText,
                      hintStyle: const TextStyle(
                        color: Colors.grey,
                        fontSize: 15,
                      ),
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, color: Colors.grey),
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged('');
                                FocusScope.of(context).unfocus();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
              ),
              const SizedBox(width: 10),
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
            ],
          ),
          if (_hasActiveFilters()) _buildActiveFiltersBar(),
          if (_searchQuery.isNotEmpty) _buildSearchSuggestions(),
        ],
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
        child: ListView(scrollDirection: Axis.horizontal, children: chips),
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

  Widget _buildSearchSuggestions() {
    if (_searchQuery.isEmpty) return const SizedBox.shrink();

    if (_isSearching) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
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

    if (_searchResults.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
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

    final suggestions = _searchResults.take(5).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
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
          separatorBuilder: (_, _) => const Divider(height: 1),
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
                    ? CachedNetworkImage(
                        imageUrl: event.imageUrl,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Container(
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
                '${event.location} • ${_eventDateLabel(event)}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () {
                FocusScope.of(context).unfocus();
                _searchController.text = event.title;
                _onSearchChanged('');
                _navigateToDetail(event);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildHorizontalList(List<EventModel> events) {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 20),
        itemCount: events.length,
        itemBuilder: (context, index) {
          final event = events[index];
          return GestureDetector(
            onTap: () => _navigateToDetail(event),
            child: Container(
              width: 160,
              margin: const EdgeInsets.only(right: 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Colors.grey[300],
                image: event.imageUrl.isNotEmpty
                    ? DecorationImage(
                        image: CachedNetworkImageProvider(event.imageUrl),
                        fit: BoxFit.cover,
                        colorFilter: ColorFilter.mode(
                          Colors.black.withValues(alpha: 0.3),
                          BlendMode.darken,
                        ),
                      )
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.all(15.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _eventDateLabel(event),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                          ),
                        ),
                        Consumer<ChatProvider>(
                          builder: (context, chat, _) {
                            final count =
                                chat.unreadCounts[int.parse(event.id)] ?? 0;
                            if (count == 0) return const SizedBox.shrink();
                            return Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                count > 99 ? '99+' : '$count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeFilterDrawer extends StatefulWidget {
  final String? selectedLocation;
  final String dateQuickFilter;
  final DateTime? selectedDate;
  final DateTimeRange? selectedDateRange;
  final RangeValues priceRange;
  final String priceType;
  final void Function(
    String? location,
    String dateQuick,
    DateTime? singleDate,
    DateTimeRange? dateRange,
    RangeValues priceRange,
    String priceType,
  )
  onApply;

  const _HomeFilterDrawer({
    required this.selectedLocation,
    required this.dateQuickFilter,
    required this.selectedDate,
    required this.selectedDateRange,
    required this.priceRange,
    required this.priceType,
    required this.onApply,
  });

  @override
  State<_HomeFilterDrawer> createState() => _HomeFilterDrawerState();
}

class _HomeFilterDrawerState extends State<_HomeFilterDrawer> {
  late String? _location;
  late String _dateQuick;
  late DateTime? _startDate;
  late DateTime? _endDate;
  late RangeValues _priceRange;
  late String _priceType;

  static final List<String> _allLocations = kHomeLocationOptions.keys.toList();

  @override
  void initState() {
    super.initState();
    _location = widget.selectedLocation;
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
                    _buildDateSection(),
                    const SizedBox(height: 24),
                    _buildPriceSection(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.onApply(
                        _location,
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

  Widget _buildDateSection() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(Icons.calendar_today_outlined, l10n.data),
        const SizedBox(height: 10),
        Row(
          children: [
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
                      const Icon(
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
                      const Icon(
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
