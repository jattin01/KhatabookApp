import 'package:flutter/material.dart';

/// Brand and status accent colours that read well in both light and dark mode.
///
/// Surfaces, text, borders, soft tints and shadows change with the theme, so
/// they live in `AppPalette` and are read with `context.palette` instead.
abstract final class AppColors {
  static const Color primary = Color(0xFF16C35B);
  static const Color primaryDark = Color(0xFF0A9D45);
  static const Color accent = Color(0xFF22D162);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color success = Color(0xFF139A43);
  static const Color warning = Color(0xFFFF9A1A);
  static const Color error = Color(0xFFE24C4B);
  static const Color info = Color(0xFF3278F6);
  static const Color sale = Color(0xFF00A86B);
  static const Color payment = Color(0xFF2D7FF9);
  static const Color expense = Color(0xFFE5484D);
}
