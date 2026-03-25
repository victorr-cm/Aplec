import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import '../services/api_service_filtros.dart';
import '../utils/constants.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  List<Map<String, dynamic>> _categories = [];
  Set<int> _selectedCategoryIds = {};
  bool _isLoadingCategories = false;
  bool _isLoadingGustos = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadUserGustos();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoadingCategories = true);
    final cats = await ApiServiceFiltros().getCategorias();
    if (mounted) {
      setState(() {
        _categories = cats;
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _loadUserGustos() async {
    setState(() => _isLoadingGustos = true);
    final gustos = await _authService.getUserGustos();
    if (mounted) {
      setState(() {
        _selectedCategoryIds = gustos.toSet();
        _isLoadingGustos = false;
      });
    }
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Próximamente',
          style: TextStyle(fontFamily: 'Outfit'),
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            const SizedBox(height: 12),
            // Header
            _buildHeader(user),
            const SizedBox(height: 24),
            // Stats
            _buildStatsRow(),
            const SizedBox(height: 28),
            // Mis Listas
            _buildSection('Mis Listas', [
              _buildTile(
                Icons.bookmark_border,
                'Guardados',
                () => _showComingSoon(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.calendar_today_outlined,
                'Próximos',
                () => _showComingSoon(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.history,
                'Historial',
                () => _showComingSoon(context),
              ),
            ]),
            const SizedBox(height: 20),
            // Creador
            _buildSection('Creador', [
              _buildTile(
                Icons.grid_view_rounded,
                'Mis eventos',
                () => _showComingSoon(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.qr_code_scanner,
                'Escáner QR',
                () => _showComingSoon(context),
              ),
            ]),
            const SizedBox(height: 20),
            // Ajustes
            _buildSection('Ajustes', [
              _buildTile(
                Icons.edit_outlined,
                'Editar perfil',
                () => _showEditProfileSheet(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.notifications_outlined,
                'Notificaciones',
                () => _showComingSoon(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.language,
                'Idioma',
                () => _showComingSoon(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.help_outline,
                'Ayuda y soporte',
                () => _showComingSoon(context),
              ),
            ]),
            const SizedBox(height: 28),
            // Logout
            _buildLogoutButton(context),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ─── HEADER ──────────────────────────────────────────

  Widget _buildHeader(dynamic user) {
    return Column(
      children: [
        // Avatar with gradient border
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: CircleAvatar(
                radius: 48,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 45,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: user?.avatar != null
                      ? NetworkImage(user!.avatar!)
                      : null,
                  child: user?.avatar == null
                      ? Icon(
                          Icons.person,
                          size: 44,
                          color: Colors.grey.shade400,
                        )
                      : null,
                ),
              ),
            ),
            // Camera button
            GestureDetector(
              onTap: () => _showComingSoon(context),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.grey.shade800,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Username
        Text(
          user?.username ?? 'Usuario',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'Outfit',
            color: Colors.black87,
          ),
        ),
        if (user?.email != null) ...[
          const SizedBox(height: 4),
          Text(
            user!.email,
            style: TextStyle(
              fontSize: 14,
              fontFamily: 'Outfit',
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ],
    );
  }

  // ─── STATS ROW ───────────────────────────────────────

  Widget _buildStatsRow() {
    return Row(
      children: [
        _buildStatCard('Guardados', '0', Icons.bookmark_border),
        const SizedBox(width: 10),
        _buildStatCard('Próximos', '0', Icons.calendar_today_outlined),
        const SizedBox(width: 10),
        _buildStatCard('Historial', '0', Icons.history),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Outfit',
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontFamily: 'Outfit',
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SECTIONS ────────────────────────────────────────

  Widget _buildSection(String title, List<Widget> tiles) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFamily: 'Outfit',
              color: Colors.grey.shade500,
              letterSpacing: 1.0,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(children: tiles),
          ),
        ),
      ],
    );
  }

  Widget _buildTile(
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color? iconColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (iconColor ?? AppColors.primary).withValues(
                    alpha: 0.1,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: iconColor ?? AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.only(left: 70),
      child: Divider(height: 1, color: Colors.grey.shade200),
    );
  }

  // ─── LOGOUT ──────────────────────────────────────────

  Widget _buildLogoutButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () async {
        await context.read<AuthProvider>().logout();
        if (context.mounted) {
          Navigator.of(context, rootNavigator: true).pushReplacementNamed('/');
        }
      },
      icon: const Icon(Icons.logout, color: Colors.red),
      label: const Text(
        'Cerrar Sesión',
        style: TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.w600,
          fontFamily: 'Outfit',
        ),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        side: const BorderSide(color: Colors.red),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─── EDIT PROFILE SHEET ──────────────────────────────

  void _showEditProfileSheet(BuildContext context) {
    final user = context.read<AuthProvider>().currentUser;
    final usernameController = TextEditingController(
      text: user?.username ?? '',
    );
    Set<int> selectedCategoryIds = Set<int>.from(_selectedCategoryIds);
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (builderContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 16,
                bottom: MediaQuery.of(builderContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Title
                  const Text(
                    'Editar perfil',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Outfit',
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Username field
                  TextFormField(
                    controller: usernameController,
                    decoration: InputDecoration(
                      labelText: 'Nombre de usuario',
                      labelStyle: const TextStyle(fontFamily: 'Outfit'),
                      prefixIcon: const Icon(Icons.person_outline),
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
                  const SizedBox(height: 24),
                  // Cultural preferences
                  const Text(
                    'Gustos culturales',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Outfit',
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Selecciona las categorías que más te interesan',
                    style: TextStyle(
                      fontSize: 13,
                      fontFamily: 'Outfit',
                      color: Colors.grey.shade500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Category chips
                  if (_isLoadingCategories || _isLoadingGustos)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  else if (_categories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No hay categorías disponibles',
                        style: TextStyle(
                          fontSize: 14,
                          fontFamily: 'Outfit',
                          color: Colors.grey.shade400,
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((cat) {
                        final catId = cat['id'] as int;
                        final catName =
                            cat['nombre'] ?? cat['name'] ?? 'Sin nombre';
                        final isSelected = selectedCategoryIds.contains(catId);
                        return FilterChip(
                          label: Text(
                            catName,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13,
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                          selected: isSelected,
                          onSelected: (selected) {
                            setSheetState(() {
                              if (selected) {
                                selectedCategoryIds.add(catId);
                              } else {
                                selectedCategoryIds.remove(catId);
                              }
                            });
                          },
                          selectedColor: AppColors.primary,
                          checkmarkColor: Colors.white,
                          backgroundColor: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.grey.shade300,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 28),
                  // Save button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              final navigator = Navigator.of(builderContext);
                              final messenger = ScaffoldMessenger.of(context);
                              setSheetState(() => isSaving = true);
                              final result = await _authService
                                  .updateUserGustos(
                                    selectedCategoryIds.toList(),
                                  );

                              if (!mounted) return;

                              if (result['success'] == true) {
                                setState(() {
                                  _selectedCategoryIds = Set<int>.from(
                                    selectedCategoryIds,
                                  );
                                });
                                navigator.pop();
                                messenger.clearSnackBars();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      'Gustos actualizados',
                                      style: TextStyle(fontFamily: 'Outfit'),
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    backgroundColor: AppColors.success,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              } else {
                                setSheetState(() => isSaving = false);
                                messenger.clearSnackBars();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      result['message']?.toString() ??
                                          'No se pudieron guardar los gustos.',
                                      style: const TextStyle(
                                        fontFamily: 'Outfit',
                                      ),
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    backgroundColor: Colors.red,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Guardar cambios',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Outfit',
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
