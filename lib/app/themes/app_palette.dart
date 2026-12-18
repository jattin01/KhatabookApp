import 'package:flutter/material.dart';

/// Brightness-aware semantic colours.
///
/// Anything whose colour must change between light and dark mode (surfaces,
/// text, borders, soft status tints, shadows) comes from here via
/// `context.palette`, never from a hard-coded [Color]. Brand and status
/// accents that read well on both backgrounds stay in `AppColors`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  /// Creates a palette.
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.successSoft,
    required this.errorSoft,
    required this.onErrorSoft,
    required this.warningSoft,
    required this.onWarningSoft,
    required this.infoSoft,
    required this.shadow,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  /// Page background behind cards.
  final Color background;

  /// Cards, sheets, dialogs, inputs on a page.
  final Color surface;

  /// Secondary surface: input fills, grouped rows, chips, subtle sections.
  final Color surfaceAlt;

  /// Hairline borders and dividers.
  final Color border;

  /// Main text and icons.
  final Color textPrimary;

  /// Supporting text and icons.
  final Color textSecondary;

  /// Placeholder / disabled / tertiary text.
  final Color textMuted;

  /// Soft brand tint (selected chips, badges, highlighted rows).
  final Color primarySoft;

  /// Text / icon colour placed on [primarySoft].
  final Color onPrimarySoft;

  /// Soft tint behind success / "received" content.
  final Color successSoft;

  /// Soft tint behind error / "due" / destructive content.
  final Color errorSoft;

  /// Text / icon colour placed on [errorSoft].
  final Color onErrorSoft;

  /// Soft tint behind warning / pending content.
  final Color warningSoft;

  /// Text / icon colour placed on [warningSoft].
  final Color onWarningSoft;

  /// Soft tint behind informational content.
  final Color infoSoft;

  /// Drop-shadow colour for cards (weaker contrast needed in dark mode).
  final Color shadow;

  /// Shimmer placeholder base.
  final Color shimmerBase;

  /// Shimmer placeholder highlight.
  final Color shimmerHighlight;

  /// Light palette.
  static const AppPalette light = AppPalette(
    background: Color(0xFFF6F8F7),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF0F4F2),
    border: Color(0xFFE3E8E6),
    textPrimary: Color(0xFF17211D),
    textSecondary: Color(0xFF6D7C74),
    textMuted: Color(0xFF98A49F),
    primarySoft: Color(0xFFDCF7E7),
    onPrimarySoft: Color(0xFF0A9D45),
    successSoft: Color(0xFFE8F8ED),
    errorSoft: Color(0xFFFFEBEE),
    onErrorSoft: Color(0xFF7A281B),
    warningSoft: Color(0xFFFFF3E0),
    onWarningSoft: Color(0xFFF57C00),
    infoSoft: Color(0xFFE3EDFF),
    shadow: Color(0x14000000),
    shimmerBase: Color(0xFFE3E9E6),
    shimmerHighlight: Color(0xFFF8FBF9),
  );

  /// Dark palette.
  static const AppPalette dark = AppPalette(
    background: Color(0xFF0E1411),
    surface: Color(0xFF161F1A),
    surfaceAlt: Color(0xFF1E2A24),
    border: Color(0xFF2C3A33),
    textPrimary: Color(0xFFF3F7F4),
    textSecondary: Color(0xFFB6C3BC),
    textMuted: Color(0xFF85948C),
    primarySoft: Color(0xFF143524),
    onPrimarySoft: Color(0xFF6BE69A),
    successSoft: Color(0xFF12301F),
    errorSoft: Color(0xFF3A1A1C),
    onErrorSoft: Color(0xFFFF8A80),
    warningSoft: Color(0xFF3A2A12),
    onWarningSoft: Color(0xFFFFB547),
    infoSoft: Color(0xFF16243F),
    shadow: Color(0x52000000),
    shimmerBase: Color(0xFF25312B),
    shimmerHighlight: Color(0xFF314039),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? successSoft,
    Color? errorSoft,
    Color? onErrorSoft,
    Color? warningSoft,
    Color? onWarningSoft,
    Color? infoSoft,
    Color? shadow,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      successSoft: successSoft ?? this.successSoft,
      errorSoft: errorSoft ?? this.errorSoft,
      onErrorSoft: onErrorSoft ?? this.onErrorSoft,
      warningSoft: warningSoft ?? this.warningSoft,
      onWarningSoft: onWarningSoft ?? this.onWarningSoft,
      infoSoft: infoSoft ?? this.infoSoft,
      shadow: shadow ?? this.shadow,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      border: mix(border, other.border),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      primarySoft: mix(primarySoft, other.primarySoft),
      onPrimarySoft: mix(onPrimarySoft, other.onPrimarySoft),
      successSoft: mix(successSoft, other.successSoft),
      errorSoft: mix(errorSoft, other.errorSoft),
      onErrorSoft: mix(onErrorSoft, other.onErrorSoft),
      warningSoft: mix(warningSoft, other.warningSoft),
      onWarningSoft: mix(onWarningSoft, other.onWarningSoft),
      infoSoft: mix(infoSoft, other.infoSoft),
      shadow: mix(shadow, other.shadow),
      shimmerBase: mix(shimmerBase, other.shimmerBase),
      shimmerHighlight: mix(shimmerHighlight, other.shimmerHighlight),
    );
  }
}
