import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../gen_l10n/app_localizations.dart';

class EditProfileGeneralScreen extends StatefulWidget {
  final AuthService? authService;

  const EditProfileGeneralScreen({super.key, this.authService});

  @override
  State<EditProfileGeneralScreen> createState() =>
      _EditProfileGeneralScreenState();
}

class _EditProfileGeneralScreenState extends State<EditProfileGeneralScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _usernameController;
  late TextEditingController _bioController;

  DateTime? _selectedBirthDate;
  bool _isSaving = false;
  String? _usernameError;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    _usernameController = TextEditingController(text: user?.username ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');

    if (user?.birthDate != null && user!.birthDate!.isNotEmpty) {
      _selectedBirthDate = DateTime.tryParse(user.birthDate!);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  bool _hasChanges() {
    final user = context.read<AuthProvider>().currentUser;
    final currentUsername = user?.username ?? '';
    final currentBio = user?.bio ?? '';
    String? currentBirthDate = user?.birthDate;

    final newUsername = _usernameController.text.trim();
    final newBio = _bioController.text.trim();
    final newBirthDateStr = _selectedBirthDate != null
        ? '${_selectedBirthDate!.year}-${_selectedBirthDate!.month.toString().padLeft(2, '0')}-${_selectedBirthDate!.day.toString().padLeft(2, '0')}'
        : null;

    // Normalize empty strings/nulls for comparison
    final bioChanged = newBio != currentBio;
    final usernameChanged = newUsername != currentUsername;

    bool dateChanged = false;
    if (currentBirthDate != null && currentBirthDate.length >= 10) {
      currentBirthDate = currentBirthDate.substring(0, 10);
    }
    final normalizedNewBirthDate = newBirthDateStr;
    dateChanged = normalizedNewBirthDate != currentBirthDate;

    return usernameChanged || bioChanged || dateChanged;
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges()) return true;

    final l10n = AppLocalizations.of(context)!;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          l10n.descartarCanvisTitol,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          l10n.descartarCanvisMissatge,
          style: const TextStyle(fontFamily: 'Outfit'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.continuaEditant),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.surt),
          ),
        ],
      ),
    );

    return discard ?? false;
  }

  String? _validateUsername(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) {
      return l10n.nomUsuariNoPotEstarBuit;
    }
    final trimmed = value.trim();
    if (trimmed.length < 3) {
      return l10n.minim3CaractersPerfil;
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(trimmed)) {
      return l10n.nomesLletresXifresGuioBaixPerfil;
    }
    return null;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedBirthDate = picked;
      });
    }
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString();
    return '$d/$m/$y';
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_usernameError != null) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _usernameError = null;
    });

    final user = context.read<AuthProvider>().currentUser;
    final newUsername = _usernameController.text.trim();
    final newBio = _bioController.text.trim();

    // Only include birth_date if the user actually selected one.
    // Never send an empty string — Django's DateField will reject it.
    final String? newBirthDateStr = _selectedBirthDate != null
        ? '${_selectedBirthDate!.year}-${_selectedBirthDate!.month.toString().padLeft(2, '0')}-${_selectedBirthDate!.day.toString().padLeft(2, '0')}'
        : null;

    // Capture context-dependent objects before any async gaps
    final authProvider = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      // Check username availability if changed
      if (newUsername != (user?.username ?? '')) {
        final available = await (widget.authService ?? AuthService())
            .checkUsername(newUsername);
        if (available == false) {
          if (!mounted) return;
          setState(() {
            _isSaving = false;
            _usernameError = l10n.nomUsuariJaEnUsPerfil;
          });
          return;
        }
      }

      final result = await authProvider.updateProfile(
        username: newUsername,
        bio: newBio,
        birthDate: newBirthDateStr,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              l10n.perfilActualitzat,
              style: const TextStyle(fontFamily: 'Outfit'),
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        navigator.pop();
      } else {
        setState(() {
          _isSaving = false;
          _usernameError = result['message'] ?? l10n.errorDesarCanvis;
        });
      }
    } catch (_) {
      setState(() {
        _isSaving = false;
        _usernameError = l10n.errorDesarCanvis;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope(
      canPop: !_hasChanges(),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          nav.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            l10n.seccioGeneral,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: Colors.black87,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _usernameController,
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
                      errorText: _usernameError,
                    ),
                    validator: (val) => _validateUsername(val, l10n),
                    style: const TextStyle(fontFamily: 'Outfit'),
                    onChanged: (_) {
                      if (_usernameError != null) {
                        setState(() {
                          _usernameError = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _bioController,
                    maxLines: 4,
                    maxLength: 150,
                    decoration: InputDecoration(
                      labelText: l10n.biografiaLabel,
                      hintText: l10n.biografiaHint,
                      labelStyle: const TextStyle(fontFamily: 'Outfit'),
                      hintStyle: TextStyle(
                        fontFamily: 'Outfit',
                        color: Colors.grey.shade400,
                      ),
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
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _pickBirthDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.cake_outlined,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.dataNaixementLabel,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _selectedBirthDate != null
                                      ? _formatDate(_selectedBirthDate!)
                                      : 'Seleccionar fecha',
                                  style: const TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.calendar_today,
                            color: Colors.grey.shade600,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isSaving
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
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Outfit',
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
