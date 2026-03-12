import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:aplec/utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- THEME SWITCHER ---
  // Change this to test different designs easily!
  // Options: LoginTheme.solidCard, LoginTheme.glassmorphism, LoginTheme.softGlass, LoginTheme.minimalist
  final LoginTheme _currentTheme = LoginTheme.minimalist;

  void _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final authProvider = context.read<AuthProvider>();
      final success = await authProvider.login(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        if (success) {
           Navigator.pushReplacementNamed(context, '/home');
        } else {
           setState(() {
             _errorMessage = authProvider.error ?? 'Falló el inicio de sesión';
           });
        }
      }
    }
  }

  void _loginAsGuest() {
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Dynamic Background based on theme
          _buildBackground(),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: _isLoading
                    ? _buildLoading()
                    : _errorMessage != null
                    ? _buildError()
                    : _buildThemeContainer(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    if (_currentTheme == LoginTheme.minimalist) {
      return Container(color: Colors.white);
    }
    if (_currentTheme == LoginTheme.softGlass) {
      // Soft blurred background with muted versions of the brand colors
      return Stack(
        children: [
          Container(color: const Color(0xFF2A1B38)), // Deep dark purple base
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent1.withValues(alpha: 0.3), // Muted Coral
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.secondary.withValues(
                  alpha: 0.4,
                ), // Muted Purple
              ),
            ),
          ),
          // Blur everything together
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 80.0, sigmaY: 80.0),
            child: Container(color: Colors.transparent),
          ),
        ],
      );
    }

    // Default vibrant gradient background for solid and glass
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
    );
  }

  // --- THEME ROUTER ---
  Widget _buildThemeContainer() {
    switch (_currentTheme) {
      case LoginTheme.solidCard:
        return _buildSolidCardTheme();
      case LoginTheme.glassmorphism:
        return _buildGlassmorphismTheme();
      case LoginTheme.softGlass:
        return _buildSoftGlassTheme();
      case LoginTheme.minimalist:
        return _buildMinimalistTheme();
    }
  }

  // ==========================================
  // THEME 1: SOLID CARD (Current Version)
  // ==========================================
  Widget _buildSolidCardTheme() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            spreadRadius: 2,
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        color: AppColors.background,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 48.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildLogo(isDark: true, useTransparentLogo: false),
                const SizedBox(height: 48),
                _buildEmailField(isDark: false),
                const SizedBox(height: 16),
                _buildPasswordField(isDark: false),
                _buildForgotPassword(isDark: false),
                const SizedBox(height: 24),
                _buildLoginButton(styleType: 0), // Default solid
                const SizedBox(height: 16),
                _buildGuestButton(), // Added guest button
                const SizedBox(height: 24),
                _buildSignUpText(isDark: false),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // THEME 2: GLASSMORPHISM (Vibrant Concept)
  // ==========================================
  Widget _buildGlassmorphismTheme() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 32.0,
              vertical: 48.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // the normal logo is white background, transparent is better here too
                  _buildLogo(isDark: false, useTransparentLogo: true),
                  const SizedBox(height: 48),
                  _buildEmailField(isDark: true),
                  const SizedBox(height: 16),
                  _buildPasswordField(isDark: true),
                  _buildForgotPassword(isDark: true),
                  const SizedBox(height: 24),
                  _buildLoginButton(styleType: 1), // Glass button
                  const SizedBox(height: 16),
                  _buildGuestButton(isDark: true),
                  const SizedBox(height: 24),
                  _buildSignUpText(isDark: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // THEME 3: SOFT GLASS (Elegant/Muted Concept)
  // ==========================================
  Widget _buildSoftGlassTheme() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 25.0, sigmaY: 25.0), // Stronger blur
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1), // Even more transparent
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2), // Very subtle border
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 30,
                spreadRadius: -5,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 32.0,
              vertical: 48.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildLogo(
                    isDark: false,
                    useTransparentLogo: true,
                  ), // Using transparent logo
                  const SizedBox(height: 48),
                  _buildEmailField(isDark: true, isSoft: true),
                  const SizedBox(height: 16),
                  _buildPasswordField(isDark: true, isSoft: true),
                  _buildForgotPassword(isDark: true),
                  const SizedBox(height: 24),
                  _buildLoginButton(styleType: 2), // Soft button
                  const SizedBox(height: 16),
                  _buildGuestButton(isDark: true),
                  const SizedBox(height: 24),
                  _buildSignUpText(isDark: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // THEME 4: MINIMALIST (Apple / Instagram style)
  // ==========================================
  Widget _buildMinimalistTheme() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 48.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 64),
            _buildLogo(isDark: true, useTransparentLogo: false),
            const SizedBox(height: 64),
            _buildEmailField(isDark: false, isMinimal: true),
            const SizedBox(height: 16),
            _buildPasswordField(isDark: false, isMinimal: true),
            _buildForgotPassword(isDark: false),
            const SizedBox(height: 32),
            _buildLoginButton(styleType: 3), // Minimalist
            const SizedBox(height: 16),
            _buildGuestButton(),
            const SizedBox(height: 48),
            _buildSignUpText(isDark: false),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // SHARED COMPONENTS
  // ==========================================

  Widget _buildLogo({required bool isDark, required bool useTransparentLogo}) {
    String logoAsset = useTransparentLogo
        ? 'assets/images/logoTrans.png'
        : 'assets/images/logo.png';
    return Center(
      child: Image.asset(
        logoAsset,
        height: 130,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Text(
          AppStrings.appTitle,
          style: GoogleFonts.outfit(
            fontSize: 48,
            fontWeight: FontWeight.w900,
            color: isDark ? AppColors.primary : Colors.white,
            letterSpacing: -1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildEmailField({
    required bool isDark,
    bool isSoft = false,
    bool isMinimal = false,
  }) {
    Color textColor = isDark ? Colors.white : Colors.black87;
    Color labelColor = isDark
        ? (isSoft ? Colors.white54 : Colors.white70)
        : Colors.grey[600]!;
    Color borderColor = isMinimal
        ? Colors.transparent
        : (isDark
              ? (isSoft ? Colors.white24 : Colors.white30)
              : Colors.grey.shade300);
    Color fillColor = isMinimal
        ? Colors.grey[100]!
        : (isDark
              ? Colors.white.withValues(alpha: isSoft ? 0.05 : 0.1)
              : Colors.grey[50]!);
    double radius = isSoft ? 12 : (isMinimal ? 12 : 8);

    return TextFormField(
      controller: _emailController,
      decoration: InputDecoration(
        labelText: AppStrings.emailLabel,
        labelStyle: GoogleFonts.outfit(color: labelColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: isMinimal
              ? BorderSide.none
              : BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: isMinimal
              ? BorderSide.none
              : BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: isMinimal
              ? const BorderSide(color: AppColors.primary, width: 1.5)
              : BorderSide(color: isDark ? Colors.white : AppColors.primary),
        ),
        prefixIcon: Icon(Icons.email_outlined, color: labelColor),
        filled: true,
        fillColor: fillColor,
      ),
      keyboardType: TextInputType.emailAddress,
      style: GoogleFonts.outfit(color: textColor),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Por favor ingrese su correo';
        }
        if (!value.contains('@')) return 'Correo no válido';
        return null;
      },
    );
  }

  Widget _buildPasswordField({
    required bool isDark,
    bool isSoft = false,
    bool isMinimal = false,
  }) {
    Color textColor = isDark ? Colors.white : Colors.black87;
    Color labelColor = isDark
        ? (isSoft ? Colors.white54 : Colors.white70)
        : Colors.grey[600]!;
    Color borderColor = isMinimal
        ? Colors.transparent
        : (isDark
              ? (isSoft ? Colors.white24 : Colors.white30)
              : Colors.grey.shade300);
    Color fillColor = isMinimal
        ? Colors.grey[100]!
        : (isDark
              ? Colors.white.withValues(alpha: isSoft ? 0.05 : 0.1)
              : Colors.grey[50]!);
    double radius = isSoft ? 12 : (isMinimal ? 12 : 8);

    return TextFormField(
      controller: _passwordController,
      decoration: InputDecoration(
        labelText: AppStrings.passwordLabel,
        labelStyle: GoogleFonts.outfit(color: labelColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: isMinimal
              ? BorderSide.none
              : BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: isMinimal
              ? BorderSide.none
              : BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: isMinimal
              ? const BorderSide(color: AppColors.primary, width: 1.5)
              : BorderSide(color: isDark ? Colors.white : AppColors.primary),
        ),
        prefixIcon: Icon(Icons.lock_outline, color: labelColor),
        filled: true,
        fillColor: fillColor,
      ),
      obscureText: true,
      style: GoogleFonts.outfit(color: textColor),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Por favor ingrese su contraseña';
        }
        if (value.length < 6) return 'Mínimo 6 caracteres';
        return null;
      },
    );
  }

  Widget _buildForgotPassword({required bool isDark}) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () {},
        child: Text(
          '¿Olvidaste tu contraseña?',
          style: GoogleFonts.outfit(
            color: isDark ? Colors.white70 : AppColors.primary,
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildLoginButton({int styleType = 0}) {
    // 0 = Solid, 1 = Vibrant Glass, 2 = Soft Glass, 3 = Minimalist
    bool isSoft = styleType == 2;
    bool isMinimal = styleType == 3;
    bool useGlassStyle = styleType == 1 || styleType == 2;
    double radius = isSoft ? 12 : (isMinimal ? 30 : 8);

    return Container(
      decoration: BoxDecoration(
        color: useGlassStyle
            ? Colors.white.withValues(alpha: isSoft ? 0.15 : 0.25)
            : null,
        gradient: useGlassStyle ? null : AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(radius),
        border: useGlassStyle
            ? Border.all(
                color: Colors.white.withValues(alpha: isSoft ? 0.2 : 0.54),
                width: 1,
              )
            : null,
      ),
      child: ElevatedButton(
        onPressed: _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
        child: Text(
          AppStrings.loginButton,
          style: GoogleFonts.outfit(
            fontSize: isMinimal ? 18 : 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildSignUpText({required bool isDark}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '¿No tienes cuenta? ',
          style: GoogleFonts.outfit(
            color: isDark ? Colors.white60 : Colors.grey[600],
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/register'),
          child: Text(
            'Regístrate',
            style: GoogleFonts.outfit(
              color: isDark ? Colors.white : AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGuestButton({bool isDark = false}) {
    return OutlinedButton(
      onPressed: _loginAsGuest,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        side: BorderSide(
          color: isDark
              ? Colors.white54
              : AppColors.primary.withValues(alpha: 0.5),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            _currentTheme == LoginTheme.minimalist ? 30 : 8,
          ),
        ),
      ),
      child: Text(
        'Acceso Invitado (Modo Debug)',
        style: GoogleFonts.outfit(
          color: isDark ? Colors.white70 : AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // --- STATE WIDGETS ---
  Widget _buildLoading() {
    bool isWhiteBg = _currentTheme == LoginTheme.minimalist;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(
          color: isWhiteBg ? AppColors.primary : Colors.white,
        ),
        const SizedBox(height: 16),
        Text(
          AppStrings.loading,
          style: GoogleFonts.outfit(
            color: isWhiteBg ? Colors.black87 : Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    bool isWhiteBg = _currentTheme == LoginTheme.minimalist;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.error_outline,
          size: 48,
          color: isWhiteBg ? AppColors.error : Colors.white,
        ),
        const SizedBox(height: 16),
        Text(
          _errorMessage ?? AppStrings.error,
          style: GoogleFonts.outfit(
            color: isWhiteBg ? Colors.black87 : Colors.white,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () => setState(() => _errorMessage = null),
          child: const Text(AppStrings.retry),
        ),
      ],
    );
  }
}
