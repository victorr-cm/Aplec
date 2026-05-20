import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/auth_provider.dart';
import '../providers/event_provider.dart';
import '../providers/saved_events_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/locale_provider.dart';
import '../services/auth_service.dart';
import '../services/proximos_events_service.dart';
import 'join_by_code_dialog.dart';
import 'my_entrades_screen.dart';
import 'my_events_screen.dart';
import 'proximos_events_screen.dart';
import 'saved_events/saved_events_screen.dart';
import 'event_history_screen.dart';
import '../utils/constants.dart';
import '../gen_l10n/app_localizations.dart';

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

  void _showNotificationSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NotificationSettingsSheet(),
    );
  }

  void _showComingSoon(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.proxImament,
          style: const TextStyle(fontFamily: 'Outfit'),
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _showLanguagePicker(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeProvider = context.read<LocaleProvider>();
    final current = localeProvider.locale.languageCode;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16, top: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 20, bottom: 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.seleccionaIdioma,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Outfit',
                        color: Colors.grey.shade500,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
                _LanguageOption(
                  label: l10n.catala,
                  languageCode: 'ca',
                  isSelected: current == 'ca',
                  onTap: () {
                    localeProvider.setLocale(const Locale('ca'));
                    Navigator.of(sheetContext).pop();
                  },
                ),
                _LanguageOption(
                  flag: '🇪🇸',
                  label: l10n.castella,
                  languageCode: 'es',
                  isSelected: current == 'es',
                  onTap: () {
                    localeProvider.setLocale(const Locale('es'));
                    Navigator.of(sheetContext).pop();
                  },
                ),
                _LanguageOption(
                  flag: '🇬🇧',
                  label: l10n.angles,
                  languageCode: 'en',
                  isSelected: current == 'en',
                  onTap: () {
                    localeProvider.setLocale(const Locale('en'));
                    Navigator.of(sheetContext).pop();
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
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
                        onTap: () =>
                            Navigator.of(sheetContext).pop(ImageSource.camera),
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
                              Icon(
                                Icons.camera_alt_outlined,
                                color: AppColors.primary,
                                size: 28,
                              ),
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
                        onTap: () =>
                            Navigator.of(sheetContext).pop(ImageSource.gallery),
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
                              Icon(
                                Icons.photo_library_outlined,
                                color: AppColors.primary,
                                size: 28,
                              ),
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
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            const SizedBox(height: 12),
            _buildHeader(user, l10n),
            const SizedBox(height: 24),
            _buildStatsRow(l10n),
            const SizedBox(height: 28),
            _buildSection(l10n.misListes, [
              _buildTile(
                Icons.bookmark_border,
                l10n.guardats,
                () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SavedEventsScreen()),
                ),
              ),
              _buildDivider(),
              _buildTile(
                Icons.calendar_today_outlined,
                l10n.proxims,
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ProximosEventsScreen(),
                  ),
                ),
              ),
              _buildDivider(),
              _buildTile(
                Icons.history,
                l10n.historial,
                () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EventHistoryScreen()),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            _buildSection(l10n.esdevenimentsPrivats, [
              _buildTile(
                Icons.grid_view_rounded,
                l10n.elsmeusEsdeveniments,
                () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => MyEventsScreen())),
              ),
              _buildDivider(),
              _buildTile(
                Icons.confirmation_number_outlined,
                l10n.lesMevesEntrades,
                () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MyEntradesScreen()),
                ),
              ),
              _buildDivider(),
              _buildTile(
                Icons.tag_rounded,
                l10n.unirsPerCodi,
                () => showDialog<void>(
                  context: context,
                  builder: (_) => JoinByCodeDialog(),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            _buildSection(l10n.ajustos, [
              _buildTile(
                Icons.edit_outlined,
                l10n.editarPerfil,
                () => _showEditProfileSheet(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.notifications_outlined,
                l10n.notificacions,
                () => _showNotificationSettingsSheet(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.language,
                l10n.idioma,
                () => _showLanguagePicker(context),
              ),
              _buildDivider(),
              _buildTile(
                Icons.help_outline,
                l10n.ajudaSuport,
                () => _showComingSoon(context),
              ),
            ]),
            const SizedBox(height: 28),
            _buildLogoutButton(context, l10n),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ─── HEADER ──────────────────────────────────────────

  Widget _buildHeader(dynamic user, AppLocalizations l10n) {
    return Column(
      children: [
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
        Text(
          user?.username ?? l10n.usuari,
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

  Widget _buildStatsRow(AppLocalizations l10n) {
    return Consumer<SavedEventsProvider>(
      builder: (context, savedProvider, _) {
        return Row(
          children: [
            _buildStatCard(
              l10n.guardats,
              '${savedProvider.savedEvents.length}',
              Icons.bookmark_border,
            ),
            const SizedBox(width: 10),
            _buildStatCard(
              l10n.proxims,
              '$_proximosCount',
              Icons.calendar_today_outlined,
            ),
            const SizedBox(width: 10),
            _buildStatCard(l10n.historial, '0', Icons.history),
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

  Widget _buildLogoutButton(BuildContext context, AppLocalizations l10n) {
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
      label: Text(
        l10n.tancaSessio,
        style: const TextStyle(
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

  String? _validateUsername(String value, AppLocalizations l10n) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return l10n.nomUsuariNoPotEstarBuit;
    if (trimmed.length < 3) return l10n.minim3CaractersPerfil;
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(trimmed)) {
      return l10n.nomesLletresXifresGuioBaixPerfil;
    }
    return null;
  }

  void _showEditProfileSheet(BuildContext context) {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;
    final l10n = AppLocalizations.of(context)!;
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
                  Text(
                    l10n.editarPerfil,
                    style: const TextStyle(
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
                      labelText: l10n.nomDUsuariPerfil,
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

                              final validationError = _validateUsername(
                                newUsername,
                                l10n,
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

                              if (newUsername != currentUsername) {
                                final available = await authService
                                    .checkUsername(newUsername);
                                if (available == false) {
                                  setSheetState(() {
                                    isSaving = false;
                                    errorText = l10n.nomUsuariJaEnUsPerfil;
                                  });
                                  return;
                                }
                              }

                              final result = await authService.updateProfile(
                                username: newUsername,
                              );

                              if (result['success'] != true) {
                                setSheetState(() {
                                  isSaving = false;
                                  errorText =
                                      result['message'] as String? ??
                                      l10n.errorDesarCanvis;
                                });
                                return;
                              }

                              await authProvider.refreshCurrentUser();

                              if (builderContext.mounted) {
                                Navigator.of(builderContext).pop();
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.perfilActualitzat,
                                      style: const TextStyle(
                                        fontFamily: 'Outfit',
                                      ),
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
                          : Text(
                              l10n.desaCanvis,
                              style: const TextStyle(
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

// ─── Language Option Widget ───────────────────────────

class _SenyeraFlag extends StatelessWidget {
  const _SenyeraFlag();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 20,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Column(
          children: List.generate(
            9,
            (i) => Expanded(
              child: Container(
                color: i % 2 == 0
                    ? const Color(0xFFFFCC00)
                    : const Color(0xFFCC0000),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  final String? flag;
  final String label;
  final String languageCode;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageOption({
    this.flag,
    required this.label,
    required this.languageCode,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              if (languageCode == 'ca')
                const _SenyeraFlag()
              else
                Text(flag ?? '', style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontFamily: 'Outfit',
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? AppColors.primary : Colors.black87,
                  ),
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: AppColors.primary, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationSettingsSheet extends StatelessWidget {
  const _NotificationSettingsSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Consumer<NotificationProvider>(
            builder: (context, provider, child) {
              return Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_active,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.configuracioNotificacions,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              fontFamily: 'Outfit',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: provider.isLoadingSettings
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          )
                        : ListView(
                            controller: scrollController,
                            padding: const EdgeInsets.all(16),
                            children: [
                              _buildSwitchTile(
                                context: context,
                                provider: provider,
                                keyName: 'solicitud',
                                title: l10n.solicitudsAcceso,
                                icon: Icons.person_add_alt_1,
                              ),
                              _buildSwitchTile(
                                context: context,
                                provider: provider,
                                keyName: 'recordatorio',
                                title: l10n.recordatoris,
                                icon: Icons.event_available,
                              ),
                              _buildSwitchTile(
                                context: context,
                                provider: provider,
                                keyName: 'decision',
                                title: l10n.decisions,
                                icon: Icons.gavel,
                              ),
                              _buildSwitchTile(
                                context: context,
                                provider: provider,
                                keyName: 'chat',
                                title: l10n.missatgesChat,
                                icon: Icons.chat_bubble_outline,
                              ),
                              _buildSwitchTile(
                                context: context,
                                provider: provider,
                                keyName: 'inactividad',
                                title: l10n.alertesInactivitat,
                                icon: Icons.warning_amber_rounded,
                              ),
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSwitchTile({
    required BuildContext context,
    required NotificationProvider provider,
    required String keyName,
    required String title,
    required IconData icon,
  }) {
    final value = provider.settings[keyName] ?? true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: SwitchListTile(
          value: value,
          onChanged: (newValue) async {
            final success = await provider.updateSetting(keyName, newValue);
            if (!success && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Error al actualizar preferencia'),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          activeThumbColor: AppColors.primary,
          secondary: Icon(icon, color: AppColors.primary),
          title: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w500,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}
