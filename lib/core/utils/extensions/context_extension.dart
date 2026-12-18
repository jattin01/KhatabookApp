import 'package:hisabwalla/app/themes/app_palette.dart';
import 'package:hisabwalla/app/themes/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Shared [BuildContext] convenience getters.
extension BuildContextX on BuildContext {
  /// Current theme.
  ThemeData get theme => Theme.of(this);

  /// Current color scheme.
  ColorScheme get colors => Theme.of(this).colorScheme;

  /// Brightness-aware app colours (surfaces, text, borders, soft tints).
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ??
      (isDarkMode ? AppPalette.dark : AppPalette.light);

  /// App text styles coloured for the active theme.
  AppThemedTextStyles get textStyles => AppThemedTextStyles(palette);

  /// Whether the active theme is dark.
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  /// Pops the current route when possible.
  void maybePopSafe<T extends Object?>([T? result]) {
    if (Navigator.canPop(this)) {
      Navigator.pop<T>(this, result);
    }
  }
}
