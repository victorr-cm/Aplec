import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/auth_provider.dart';
import '../providers/event_provider.dart';
import '../providers/saved_events_provider.dart';
import '../providers/notification_provider.dart';
import '../services/auth_service.dart';
import '../services/proximos_events_service.dart';
import 'my_events_screen.dart';
import 'proximos_events_screen.dart';
import 'saved_events/saved_events_screen.dart';
import 'event_history_screen.dart';
import '../utils/constants.dart';
import '../widgets/notification_bell.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _proximosCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SavedEventsProvider>().loadSavedEvents();
      _loadProximosCount();
    });
  }

  Future<void> _loadProximosCount() async {
    try {
      final events = await ProximosEventsService().getProximos();
      if (mounted) setState(() => _proximosCount = events.length);
    } catch (_) {
      // Count stays 0 on error
    }
  }

  void _showNotificationsPanel(BuildContext context) {
    context.read<NotificationProvider>().markAllSeen();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NotificationPanel(),
    );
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

  Future<void> _selectAndUploadAvatar(BuildContext context) async {
    final picker = ImagePicker();

    // Mostrar un bottom sheet premium para elegir el origen de la foto
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                const Text(
                  'Foto de perfil',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Outfit',
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Selecciona una foto para tu perfil de Aplec.',
                  style: TextStyle(
                    fontSize: 14,
                    fontFamily: 'Outfit',
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade200),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.camera_alt_outlined, color: AppColors.primary, size: 28),
                              SizedBox(height: 8),
                              Text(
                                'Cámara',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Outfit',
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: InkWell(
                        onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade200),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo_library_outlined, color: AppColors.primary, size: 28),
                              SizedBox(height: 8),
                              Text(
                                'Galería',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Outfit',
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );

    if (source == null) return;

    try {
      final XFile? pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1020,
        maxHeight: 1020,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      if (!context.mounted) return;

      // Mostrar diálogo de carga
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext loadingContext) {
          return const Center(
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text(
                      'Subiendo foto de perfil...',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );

      final authProvider = context.read<AuthProvider>();
      final result = await authProvider.changeAvatar(File(pickedFile.path));

      if (!context.mounted) return;
      Navigator.of(context).pop(); // Cerrar diálogo de carga

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Foto de perfil actualizada correctamente.',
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
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'Error al subir la foto de perfil.',
              style: const TextStyle(fontFamily: 'Outfit'),
            ),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        // En caso de que el loading dialog siga abierto
        if (Navigator.canPop(context)) {
          Navigator.of(context).pop();
        }
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Ocurrió un error inesperado.',
              style: TextStyle(fontFamily: 'Outfit'),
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
    }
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
                () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SavedEventsScreen()),
                ),
              ),
              _buildDivider(),
              _buildTile(
                Icons.calendar_today_outlined,
                'Próximos',
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ProximosEventsScreen(),
                  ),
                ),
              ),
              _buildDivider(),
              _buildTile(
                Icons.history,
                'Historial',
                () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EventHistoryScreen()),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            // Creador
            _buildSection('Creador', [
              _buildTile(
                Icons.grid_view_rounded,
                'Mis eventos',
                () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => MyEventsScreen())),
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
                () => _showNotificationsPanel(context),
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
              onTap: () => _selectAndUploadAvatar(context),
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
    return Consumer<SavedEventsProvider>(
      builder: (context, savedProvider, _) {
        return Row(
          children: [
            _buildStatCard(
              'Guardados',
              '${savedProvider.savedEvents.length}',
              Icons.bookmark_border,
            ),
            const SizedBox(width: 10),
            _buildStatCard(
              'Próximos',
              '$_proximosCount',
              Icons.calendar_today_outlined,
            ),
            const SizedBox(width: 10),
            _buildStatCard('Historial', '0', Icons.history),
          ],
        );
      },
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
        context.read<EventProvider>().clearCache();
        context.read<NotificationProvider>().stop();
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

  String? _validateUsername(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'El nombre de usuario no puede estar vacío.';
    if (trimmed.length < 3) return 'Mínimo 3 caracteres.';
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(trimmed)) {
      return 'Solo letras, números y guión bajo (_).';
    }
    return null;
  }

  void _showEditProfileSheet(BuildContext context) {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;
    final usernameController = TextEditingController(
      text: user?.username ?? '',
    );
    final authService = AuthService();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        bool isSaving = false;
        String? errorText;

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
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Colors.red,
                          width: 2,
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Colors.red,
                          width: 2,
                        ),
                      ),
                      errorText: errorText,
                      errorStyle: const TextStyle(fontFamily: 'Outfit'),
                    ),
                    style: const TextStyle(fontFamily: 'Outfit'),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              final newUsername = usernameController.text
                                  .trim();
                              final currentUsername = user?.username ?? '';

                              // Local validation
                              final validationError = _validateUsername(
                                newUsername,
                              );
                              if (validationError != null) {
                                setSheetState(
                                  () => errorText = validationError,
                                );
                                return;
                              }

                              setSheetState(() {
                                isSaving = true;
                                errorText = null;
                              });

                              // Check username availability if changed
                              if (newUsername != currentUsername) {
                                final available = await authService
                                    .checkUsername(newUsername);
                                if (available == false) {
                                  setSheetState(() {
                                    isSaving = false;
                                    errorText =
                                        'Este nombre de usuario ya está en uso.';
                                  });
                                  return;
                                }
                              }

                              // Update profile via PATCH
                              final result = await authService.updateProfile(
                                username: newUsername,
                              );

                              if (result['success'] != true) {
                                setSheetState(() {
                                  isSaving = false;
                                  errorText =
                                      result['message'] as String? ??
                                      'Error al guardar los cambios.';
                                });
                                return;
                              }

                              // Refresh user data in provider
                              await authProvider.refreshCurrentUser();

                              // Close sheet and show success
                              if (builderContext.mounted) {
                                Navigator.of(builderContext).pop();
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      'Perfil actualizado correctamente.',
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
                              height: 20,
                              width: 20,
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
