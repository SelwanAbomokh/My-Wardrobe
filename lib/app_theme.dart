import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Colors.deepPurple;
  static const Color accent = Color(0xFF4A90E2);
  static const Color beige = Color(0xFFF3E9DD);
  static const Color lightBlue = Color(0xFF9FD6FF);
  static const Color blush = Color(0xFFF3C6D3);
  static const Color lavender = Color(0xFFE7C6FF);
  static const Color lilac = Color(0xFFCDB4DB);

  static const LinearGradient appGradient = LinearGradient(
    colors: [blush, lavender, lilac],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient welcomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [beige, lightBlue],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFF9D4EDD), Color(0xFF7B2CBF)],
  );

  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      colorSchemeSeed: accent,
      scaffoldBackgroundColor: Colors.white,
    );
  }
}
