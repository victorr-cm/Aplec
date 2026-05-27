import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../gen_l10n/app_localizations.dart';

class RegisterScreen extends StatefulWidget {
  final AuthService? authService;

  const RegisterScreen({super.key, this.authService});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  Timer? _usernameDebounce;

  AuthService get _authService => widget.authService ?? AuthService();

  // null = not checked, 'checking', 'available', 'taken', 'invalid'
  String? _usernameStatus;
  String? _usernameHint;
  int _passwordStrength = 0;

  @override
  void initState() {
    super.initState();
    _usernameController.addListener(_onUsernameChanged);
    _passwordController.addListener(_onPasswordChanged);
  }

  void _onUsernameChanged() {
    _usernameDebounce?.cancel();
    final value = _usernameController.text.trim();

    if (value.isEmpty) {
      setState(() {
        _usernameStatus = null;
        _usernameHint = null;
      });
      return;
    }

    if (value.length < 3) {
      setState(() {
        _usernameStatus = 'invalid';
        _usernameHint = AppLocalizations.of(context)!.minim3Caracters;
      });
      return;
    }

    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
      setState(() {
        _usernameStatus = 'invalid';
        _usernameHint = AppLocalizations.of(
          context,
        )!.nomesLletresXifresGuioBaix;
      });
      return;
    }

    setState(() {
      _usernameStatus = 'checking';
      _usernameHint = null;
    });

    _usernameDebounce = Timer(const Duration(milliseconds: 600), () async {
      final available = await _authService.checkUsername(value);
      if (!mounted || _usernameController.text.trim() != value) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        if (available == null) {
          _usernameStatus = null;
          _usernameHint = null;
        } else if (available) {
          _usernameStatus = 'available';
          _usernameHint = l10n.nomUsuariDisponible;
        } else {
          _usernameStatus = 'taken';
          _usernameHint = l10n.nomUsuariJaEnUs;
        }
      });
    });
  }

  void _onPasswordChanged() {
    final password = _passwordController.text;
    int strength = 0;
    if (password.length >= 8) strength++;
    if (RegExp(r'[A-Z]').hasMatch(password)) strength++;
    if (RegExp(r'[0-9]').hasMatch(password)) strength++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=/\\]').hasMatch(password)) {
      strength++;
    }
    setState(() => _passwordStrength = strength);
  }

  Future<void> _register() async {
    final authProvider = context.read<AuthProvider>();
    final l10n = AppLocalizations.of(context)!;
    final email = _emailController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (email.isEmpty ||
        username.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showError(l10n.omplisTotsElsCamps);
      return;
    }

    if (username.length < 3) {
      _showError(l10n.nomUsuariMinim3Chars);
      return;
    }

    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
      _showError(l10n.nomUsuariFormatInvalid);
      return;
    }

    if (_usernameStatus == 'taken') {
      _showError(l10n.nomUsuariJaEnUs);
      return;
    }

    if (password != confirmPassword) {
      _showError(l10n.contrasenyesNoCoincideixen);
      return;
    }

    if (password.length < 8) {
      _showError(l10n.contrasenyaMinim8Chars);
      return;
    }

    final success = await authProvider.register(
      email,
      username,
      password,
      confirmPassword,
    );

    if (success && mounted) {
      Navigator.pushReplacementNamed(context, '/location_permission');
    } else if (mounted) {
      _showError(authProvider.error ?? l10n.errorRegistre);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    _usernameDebounce?.cancel();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Widget _buildUsernameSuffix() {
    switch (_usernameStatus) {
      case 'checking':
        return const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case 'available':
        return const Icon(Icons.check_circle, color: Colors.green);
      case 'taken':
        return const Icon(Icons.cancel, color: Colors.red);
      case 'invalid':
        return const Icon(Icons.cancel, color: Colors.red);
      default:
        return const SizedBox.shrink();
    }
  }

  Color _strengthColor() {
    if (_passwordStrength <= 1) return Colors.red;
    if (_passwordStrength == 2) return Colors.orange;
    return Colors.green;
  }

  String _strengthLabel() {
    if (_passwordController.text.isEmpty) return '';
    final l10n = AppLocalizations.of(context)!;
    if (_passwordStrength <= 1) return l10n.contrasenyaFeble;
    if (_passwordStrength == 2) return l10n.contrasenyaRegular;
    if (_passwordStrength == 3) return l10n.contrasenyaBona;
    return l10n.contrasenyaForta;
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Text(
                l10n.registrarse,
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Outfit',
                  color: AppColors.primary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.creaUnCompte,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.primary,
                  fontFamily: 'Outfit',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              _buildMinimalTextField(
                controller: _emailController,
                label: l10n.correuElectronic,
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 24),
              _buildMinimalTextField(
                controller: _usernameController,
                label: l10n.nomDUsuari,
                icon: Icons.person_outline,
                suffixIcon: _buildUsernameSuffix(),
              ),
              if (_usernameHint != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text(
                    _usernameHint!,
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'Outfit',
                      color: _usernameStatus == 'available'
                          ? Colors.green
                          : Colors.red,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              _buildMinimalTextField(
                controller: _passwordController,
                label: l10n.contrasenya,
                icon: Icons.lock_outline,
                obscureText: true,
              ),
              if (_passwordController.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _passwordStrength / 4,
                          backgroundColor: Colors.grey.shade300,
                          color: _strengthColor(),
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _strengthLabel(),
                        style: TextStyle(
                          fontSize: 12,
                          fontFamily: 'Outfit',
                          color: _strengthColor(),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              _buildMinimalTextField(
                controller: _confirmPasswordController,
                label: l10n.confirmarContrasenya,
                icon: Icons.lock_reset_outlined,
                obscureText: true,
              ),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: isLoading ? null : _register,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(
                        l10n.crearCompte,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontFamily: 'Outfit',
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(fontFamily: 'Outfit', color: Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Colors.black54,
          fontFamily: 'Outfit',
        ),
        prefixIcon: Icon(icon, color: Colors.black45),
        suffixIcon: suffixIcon != null
            ? Padding(
                padding: const EdgeInsets.only(right: 12),
                child: suffixIcon,
              )
            : null,
        suffixIconConstraints: const BoxConstraints(
          minWidth: 24,
          minHeight: 24,
        ),
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }
}
