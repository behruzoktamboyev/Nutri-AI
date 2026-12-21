import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Theme-attached scale values plus purpose-specific clamped helpers.
@immutable
class AppScaleTokens extends ThemeExtension<AppScaleTokens> {
  const AppScaleTokens({
    required this.uiScale,
    required this.fontScale,
    required this.deviceScale,
  });

  static const AppScaleTokens fallback = AppScaleTokens(
    uiScale: 1.0,
    fontScale: 1.0,
    deviceScale: 1.0,
  );

  final double uiScale;
  final double fontScale;
  final double deviceScale;

  /// Raw clamped effective UI scale.
  double get ui => _clampFinite(uiScale, 0.82, 1.25);

  /// Raw clamped effective font scale.
  double get font => _clampFinite(fontScale, 0.85, 1.40);

  /// General UI size (icons, avatars, badges, thumbs, rings).
  double s(double base, {double? min, double? max}) {
    final value = base * ui;
    final lower = min ?? 0.0;
    final upper = max ?? double.infinity;
    return _clampFinite(value, lower, upper);
  }

  /// Spacing/padding with a tight, predictable growth range.
  double gap(double base) {
    final factor = _clampFinite(ui, 0.85, 1.20);
    return base * factor;
  }

  /// Corner radii keep their shape while growing subtly.
  double radius(double base) {
    final factor = _clampFinite(ui, 0.88, 1.15);
    return base * factor;
  }

  /// Painter strokes and borders stay elegant.
  double stroke(double base) {
    final factor = _clampFinite(ui, 0.90, 1.18);
    return base * factor;
  }

  /// Accessibility-safe hit target: never below 48 logical pixels.
  double tap(double base) {
    return math.max(48.0, s(base));
  }

  /// Exact scaled line-box height for dynamic layout extent calculations.
  double lineHeight(double fontSize, double heightRatio) {
    return fontSize * font * heightRatio;
  }

  @override
  AppScaleTokens copyWith({
    double? uiScale,
    double? fontScale,
    double? deviceScale,
  }) {
    return AppScaleTokens(
      uiScale: uiScale ?? this.uiScale,
      fontScale: fontScale ?? this.fontScale,
      deviceScale: deviceScale ?? this.deviceScale,
    );
  }

  @override
  AppScaleTokens lerp(covariant AppScaleTokens? other, double t) {
    if (other == null) return this;
    return AppScaleTokens(
      uiScale: uiScale + (other.uiScale - uiScale) * t,
      fontScale: fontScale + (other.fontScale - fontScale) * t,
      deviceScale: deviceScale + (other.deviceScale - deviceScale) * t,
    );
  }
}

double _clampFinite(double value, double min, double max) {
  if (!value.isFinite) return min;
  return math.min(math.max(value, min), max);
}

extension AppScaleContext on BuildContext {
  AppScaleTokens get sc =>
      Theme.of(this).extension<AppScaleTokens>() ?? AppScaleTokens.fallback;
}
