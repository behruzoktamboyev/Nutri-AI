import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'app_scale_settings.dart';

class AppScaleValues {
  const AppScaleValues({
    required this.deviceScale,
    required this.effectiveFontScale,
    required this.effectiveUiScale,
  });

  final double deviceScale;
  final double effectiveFontScale;
  final double effectiveUiScale;
}

abstract final class AppScaleMath {
  static const double phoneBreakpoint = 600.0;
  static const double minDeviceScale = 0.90;
  static const double maxPhoneDeviceScale = 1.12;
  static const double minTabletDeviceScale = 1.05;
  static const double maxTabletDeviceScale = 1.20;
  static const double minEffectiveFont = 0.85;
  static const double maxEffectiveFont = 1.40;
  static const double minEffectiveUi = 0.82;
  static const double maxEffectiveUi = 1.25;

  static double deviceScaleFor(Size size) {
    final shortest = size.shortestSide;
    final raw = shortest / 390.0;
    if (shortest < phoneBreakpoint) {
      return raw.clamp(minDeviceScale, maxPhoneDeviceScale);
    }
    return raw.clamp(minTabletDeviceScale, maxTabletDeviceScale);
  }

  static AppScaleValues resolve({
    required AppScaleSettings settings,
    required Size size,
    required TextScaler systemTextScaler,
  }) {
    final device = deviceScaleFor(size);
    final systemScale = systemTextScaler.scale(1.0);
    final font = settings.followSystemFont
        ? (systemScale * settings.fontScale)
            .clamp(minEffectiveFont, maxEffectiveFont)
        : settings.fontScale.clamp(
            AppScaleSettings.minFontScale, AppScaleSettings.maxFontScale);
    final ui =
        (device * settings.uiScale).clamp(minEffectiveUi, maxEffectiveUi);
    return AppScaleValues(
      deviceScale: device,
      effectiveFontScale: font,
      effectiveUiScale: ui,
    );
  }
}
