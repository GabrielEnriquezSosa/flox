import 'package:flutter/material.dart';

class AppTheme {
  // Colores extraídos del diseño
  static const Color backgroundCream = Color(0xFFF7F5F0); // Fondo crema cálido
  static const Color oliveGreen = Color(0xFFA5B2A0);      // Verde oliva para botones y pill
  static const Color textDark = Color(0xFF2D2D2D);        // Texto principal

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: oliveGreen,
      scaffoldBackgroundColor: backgroundCream,
      colorScheme: const ColorScheme.light(
        primary: oliveGreen,
        surface: backgroundCream,
        onSurface: textDark,
      ),
      iconTheme: const IconThemeData(
        color: textDark,
        size: 24,
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: textDark,
          fontWeight: FontWeight.w600,
          fontSize: 24,
        ),
        bodyMedium: TextStyle(
          color: Colors.black54,
          fontSize: 14,
        ),
      ),
      useMaterial3: true,
    );
  }
}
