import 'package:hisabwalla/app/themes/app_palette.dart';
import 'package:flutter/material.dart';

/// Colour-free base text styles.
///
/// They inherit their colour from the surrounding theme / [DefaultTextStyle],
/// so they are correct in light and dark mode. For the muted variants, or a
/// base style already coloured for the current theme, use `context.textStyles`.
abstract final class AppTextStyles {
  static const TextStyle display = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.12,
  );

  static const TextStyle headline = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  static const TextStyle title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.24,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  static const TextStyle amount = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.1,
  );

  /// Size/weight of [AppThemedTextStyles.label]; colour comes from the theme.
  static const TextStyle labelBase = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );
}

/// [AppTextStyles] with colours resolved for the active theme.
@immutable
class AppThemedTextStyles {
  /// Creates the themed styles from [palette].
  const AppThemedTextStyles(this.palette);

  /// Palette used to colour the styles.
  final AppPalette palette;

  TextStyle get display => AppTextStyles.display.copyWith(color: palette.textPrimary);
  TextStyle get headline => AppTextStyles.headline.copyWith(color: palette.textPrimary);
  TextStyle get title => AppTextStyles.title.copyWith(color: palette.textPrimary);
  TextStyle get body => AppTextStyles.body.copyWith(color: palette.textPrimary);
  TextStyle get amount => AppTextStyles.amount.copyWith(color: palette.textPrimary);
  TextStyle get button => AppTextStyles.button;

  /// Supporting body text.
  TextStyle get bodyMuted =>
      AppTextStyles.body.copyWith(color: palette.textSecondary);

  /// Small label text.
  TextStyle get label =>
      AppTextStyles.labelBase.copyWith(color: palette.textSecondary);
}
