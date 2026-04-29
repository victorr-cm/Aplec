import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../services/api_service_filtros.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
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

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  late final PageController _pageController;
  bool _onboardingChecked = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().start();
    });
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

  Future<void> _maybeShowGustosOnboarding() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final authService = AuthService();
    final shouldShow = await authService.shouldShowGustosOnboarding(user.id);
    if (!mounted || !shouldShow) return;

    final categories = await ApiServiceFiltros().getCategorias();
    if (!mounted) return;

    final selected = await showDialog<Set<int>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final selectedIds = <int>{};
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tus gustos culturales'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selecciona lo que más te interesa para mejorar tus recomendaciones.',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: categories.map((cat) {
                          final catId = cat['id'] as int;
                          final catName =
                              cat['nombre'] ?? cat['name'] ?? 'Sin nombre';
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
                  child: const Text('Omitir'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(selectedIds);
                  },
                  child: const Text('Guardar'),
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
                ? 'Gustos guardados correctamente.'
                : (result['message']?.toString() ??
                      'No se pudieron guardar los gustos.'),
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
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() => _selectedIndex = index);
        },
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
            setState(() => _selectedIndex = index);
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
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: AppStrings.tabInicio,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore),
              label: AppStrings.tabDescubrir,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined),
              activeIcon: Icon(Icons.map),
              label: AppStrings.tabMapa,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.photo_album_outlined),
              activeIcon: Icon(Icons.photo_album),
              label: AppStrings.tabGamificacion,
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: AppStrings.tabPerfil,
            ),
          ],
        ),
      ),
    );
  }
}
