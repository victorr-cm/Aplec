import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../services/api_service_filtros.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../gen_l10n/app_localizations.dart';
import '../providers/saved_events_provider.dart';
import '../providers/proximos_events_provider.dart';
import '../providers/badge_provider.dart';
import '../providers/historial_events_provider.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'map_screen.dart';
import '../album/album_screen.dart';
import 'swipe_feed/swipe_feed_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  late final PageController _pageController;
  bool _onboardingChecked = false;
  DateTime? _lastResumeRefresh;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(initialPage: _selectedIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().start();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final now = DateTime.now();
    if (_lastResumeRefresh != null &&
        now.difference(_lastResumeRefresh!) < const Duration(seconds: 60)) {
      return;
    }
    _lastResumeRefresh = now;
    if (!mounted) return;
    context.read<BadgeProvider>().refreshAll();
    context.read<HistorialEventsProvider>().refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_onboardingChecked) return;

    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    _onboardingChecked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowGustosOnboarding();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const SwipeFeedScreen(),
    const MapScreen(),
    const AlbumScreen(),
    const ProfileScreen(),
  ];

  static const int _albumIndex = 3;
  static const int _profileIndex = 4;

  void _onTabChanged(int index) {
    setState(() => _selectedIndex = index);
    if (index == _albumIndex) {
      context.read<BadgeProvider>().refreshAll();
    }
    if (index == _profileIndex) {
      context.read<SavedEventsProvider>().loadSavedEvents();
      context.read<ProximosEventsProvider>().refresh();
      context.read<HistorialEventsProvider>().refresh();
    }
  }

  Future<void> _maybeShowGustosOnboarding() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final authService = AuthService();
    final shouldShow = await authService.shouldShowGustosOnboarding(user.id);
    if (!mounted || !shouldShow) return;

    final categories = await ApiServiceFiltros().getCategorias();
    if (!mounted) return;

    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;

    final selected = await showDialog<Set<int>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final selectedIds = <int>{};
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(l10n.gustosCulturals),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.seleccionaInteressos),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: categories.map((cat) {
                          final catId = cat['id'] as int;
                          final catName =
                              cat['nombre'] ?? cat['name'] ?? l10n.sinNom;
                          final isSelected = selectedIds.contains(catId);

                          return FilterChip(
                            label: Text(catName),
                            selected: isSelected,
                            onSelected: (value) {
                              setDialogState(() {
                                if (value) {
                                  selectedIds.add(catId);
                                } else {
                                  selectedIds.remove(catId);
                                }
                              });
                            },
                            selectedColor: AppColors.primary.withValues(
                              alpha: 0.2,
                            ),
                            checkmarkColor: AppColors.primary,
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(<int>{});
                  },
                  child: Text(l10n.ometre),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(selectedIds);
                  },
                  child: Text(l10n.desa),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted) return;

    if (selected != null && selected.isNotEmpty) {
      final result = await authService.updateUserGustos(selected.toList());
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['success'] == true
                ? l10n.gustosDesats
                : (result['message']?.toString() ?? l10n.noPodenDesarGustos),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: result['success'] == true
              ? AppColors.success
              : Colors.red,
        ),
      );
    }

    await authService.markGustosOnboardingSeen(user.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: (_selectedIndex == 1 || _selectedIndex == 3)
            ? const NeverScrollableScrollPhysics()
            : const ClampingScrollPhysics(),
        onPageChanged: _onTabChanged,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            _onTabChanged(index);
            _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: Colors.grey[400],
          showUnselectedLabels: true,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: const Icon(Icons.home),
              label: l10n.tabInici,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.explore_outlined),
              activeIcon: const Icon(Icons.explore),
              label: l10n.tabDescobrir,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.map_outlined),
              activeIcon: const Icon(Icons.map),
              label: l10n.tabMapa,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.photo_album_outlined),
              activeIcon: const Icon(Icons.photo_album),
              label: l10n.tabAlbumCultural,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline),
              activeIcon: const Icon(Icons.person),
              label: l10n.tabPerfil,
            ),
          ],
        ),
      ),
    );
  }
}
