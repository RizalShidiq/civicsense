import 'package:flutter/material.dart';

class AppColors {
  // Primary brand palette (white on primary = 6.38:1 WCAG AA)
  static const Color primary = Color(0xFF33609C);
  static const Color primaryDark = Color(0xFF234570);
  static const Color primaryLight = Color(0xFF5080C0);

  // Secondary colors
  static const Color secondary = Color(0xFF1976D2);
  static const Color accent = Color(0xFF1565C0);

  // Status colors — verified >= 4.5:1 with white text and >= 5.7:1 on surface tints
  static const Color success = Color(0xFF2E7D32);
  static const Color successSurface = Color(0xFFE8F5E9);
  static const Color successText = Color(0xFF1B5E20);

  static const Color warning = Color(0xFFB45309);
  static const Color warningSurface = Color(0xFFFEF3C7);
  static const Color warningText = Color(0xFF92400E);

  static const Color error = Color(0xFFC62828);
  static const Color errorSurface = Color(0xFFFFEBEE);
  static const Color errorText = Color(0xFFB71C1C);

  static const Color info = Color(0xFF1565C0);

  // Neutral colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color grey = Color(0xFF616161);
  static const Color greyLight = Color(0xFFE0E0E0);
  static const Color greyDark = Color(0xFF424242);

  // Background & surface colors
  static const Color background = Color(0xFFF5F5F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1E1E1E);

  // Text colors — verified WCAG AA (>= 4.5:1)
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF595959);
  static const Color textHint = Color(0xFF6B7280);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryLight],
  );

  static const LinearGradient darkGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.transparent, Colors.black87],
  );
}
