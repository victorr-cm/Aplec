import 'package:flutter/material.dart';

enum LoginTheme { solidCard, glassmorphism, softGlass, minimalist }

class AppStrings {
  static const String appTitle = 'L\'APLEC';
  static const String loginTitle = 'Iniciar Sesión';
  static const String emailLabel = 'Correo Electrónico';
  static const String passwordLabel = 'Contraseña';
  static const String loginButton = 'Ingresar';
  static const String loading = 'Cargando eventos...';
  static const String error = 'Ha ocurrido un error';
  static const String retry = 'Reintentar';
  static const String noData = 'No se han encontrado eventos';

  // Tabs
  static const String tabInicio = 'Inicio';
  static const String tabCrear = 'Crear';
  static const String tabDescubrir = 'Descubrir';
  static const String tabMapa = 'Mapa';
  static const String tabGamificacion = 'Album cultural';
  static const String tabPerfil = 'Perfil';
}

class AppColors {
  static const Color primary = Color(0xFFFF9F1C); // Orange
  static const Color secondary = Color(0xFF8A2BE2); // Purple
  static const Color accent1 = Color(0xFFFF6B35); // Coral
  static const Color accent2 = Color(0xFFC04CFF); // Bright Violet
  static const Color background = Colors.white;
  static const Color surface = Color(0xFFF8F9FA);
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, accent1, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
