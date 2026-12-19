import 'package:flutter/material.dart';

/// Brand palette for Nutri AI. Never hardcode colors in feature widgets.
abstract final class AppPalette {
  static const Color primary = Color(0xFF0F3D2E);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFDDF3E6);
  static const Color onPrimaryContainer = Color(0xFF0A2A20);
  static const Color secondary = Color(0xFF1F6B4F);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFF52B788);
  static const Color onAccent = Color(0xFF06210F);
  static const Color accentContainer = Color(0xFFDDF5E8);
  static const Color onAccentContainer = Color(0xFF0B3D2E);
  static const Color background = Color(0xFFF4F7F2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFEAF1EC);
  static const Color outline = Color(0xFFC9D8CF);
  static const Color onSurface = Color(0xFF10251C);
  static const Color onSurfaceMuted = Color(0xFF5C6F64);
  static const Color error = Color(0xFFC3423F);
  static const Color errorContainer = Color(0xFFFCE9E7);
  static const Color warning = Color(0xFFB26A00);
  static const Color warningContainer = Color(0xFFFFF1D6);
  static const Color info = Color(0xFF3F6FA3);
  static const Color infoContainer = Color(0xFFE6F0FA);
  static const Color delivery = Color(0xFF7B5E00);
  static const Color fat = Color(0xFF7A6A2F);
  static const Color cancelledSurface = Color(0xFFF1F1F1);
  static const Color scrim = Color(0x730A2A20);
}

@immutable
class NutriColors extends ThemeExtension<NutriColors> {
  const NutriColors({
    required this.accent,
    required this.onAccent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.muted,
    required this.warning,
    required this.warningContainer,
    required this.info,
    required this.infoContainer,
    required this.delivery,
    required this.fat,
    required this.cancelledSurface,
  });

  final Color accent;
  final Color onAccent;
  final Color accentContainer;
  final Color onAccentContainer;
  final Color muted;
  final Color warning;
  final Color warningContainer;
  final Color info;
  final Color infoContainer;
  final Color delivery;
  final Color fat;
  final Color cancelledSurface;

  static const NutriColors light = NutriColors(
    accent: AppPalette.accent,
    onAccent: AppPalette.onAccent,
    accentContainer: AppPalette.accentContainer,
    onAccentContainer: AppPalette.onAccentContainer,
    muted: AppPalette.onSurfaceMuted,
    warning: AppPalette.warning,
    warningContainer: AppPalette.warningContainer,
    info: AppPalette.info,
    infoContainer: AppPalette.infoContainer,
    delivery: AppPalette.delivery,
    fat: AppPalette.fat,
    cancelledSurface: AppPalette.cancelledSurface,
  );

  @override
  NutriColors copyWith({
    Color? accent,
    Color? onAccent,
    Color? accentContainer,
    Color? onAccentContainer,
    Color? muted,
    Color? warning,
    Color? warningContainer,
    Color? info,
    Color? infoContainer,
    Color? delivery,
    Color? fat,
    Color? cancelledSurface,
  }) {
    return NutriColors(
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentContainer: accentContainer ?? this.accentContainer,
      onAccentContainer: onAccentContainer ?? this.onAccentContainer,
      muted: muted ?? this.muted,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      info: info ?? this.info,
      infoContainer: infoContainer ?? this.infoContainer,
      delivery: delivery ?? this.delivery,
      fat: fat ?? this.fat,
      cancelledSurface: cancelledSurface ?? this.cancelledSurface,
    );
  }

  @override
  NutriColors lerp(ThemeExtension<NutriColors>? other, double t) {
    if (other is! NutriColors) return this;
    return NutriColors(
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentContainer: Color.lerp(accentContainer, other.accentContainer, t)!,
      onAccentContainer:
          Color.lerp(onAccentContainer, other.onAccentContainer, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      delivery: Color.lerp(delivery, other.delivery, t)!,
      fat: Color.lerp(fat, other.fat, t)!,
      cancelledSurface:
          Color.lerp(cancelledSurface, other.cancelledSurface, t)!,
    );
  }
}

extension NutriColorsContext on BuildContext {
  NutriColors get nutri => Theme.of(this).extension<NutriColors>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
}
