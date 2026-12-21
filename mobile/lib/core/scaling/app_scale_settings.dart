/// Persistent, user-adjustable font and UI scale settings.
class AppScaleSettings {
  const AppScaleSettings({
    this.fontScale = 1.0,
    this.uiScale = 1.0,
    this.followSystemFont = true,
  });

  static const double minFontScale = 0.85;
  static const double maxFontScale = 1.35;
  static const double fontStep = 0.05;
  static const double minUiScale = 0.85;
  static const double maxUiScale = 1.20;
  static const double uiStep = 0.05;

  static const AppScaleSettings defaults = AppScaleSettings();

  final double fontScale;
  final double uiScale;
  final bool followSystemFont;

  factory AppScaleSettings.sanitized({
    Object? fontScale,
    Object? uiScale,
    Object? followSystemFont,
  }) {
    double clampFont(Object? value) {
      if (value is! num || !value.isFinite) return 1.0;
      return value.toDouble().clamp(minFontScale, maxFontScale);
    }

    double clampUi(Object? value) {
      if (value is! num || !value.isFinite) return 1.0;
      return value.toDouble().clamp(minUiScale, maxUiScale);
    }

    return AppScaleSettings(
      fontScale: clampFont(fontScale),
      uiScale: clampUi(uiScale),
      followSystemFont: followSystemFont is bool ? followSystemFont : true,
    );
  }

  AppScaleSettings copyWith({
    double? fontScale,
    double? uiScale,
    bool? followSystemFont,
  }) {
    return AppScaleSettings.sanitized(
      fontScale: fontScale ?? this.fontScale,
      uiScale: uiScale ?? this.uiScale,
      followSystemFont: followSystemFont ?? this.followSystemFont,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppScaleSettings &&
        other.fontScale == fontScale &&
        other.uiScale == uiScale &&
        other.followSystemFont == followSystemFont;
  }

  @override
  int get hashCode => Object.hash(fontScale, uiScale, followSystemFont);
}
