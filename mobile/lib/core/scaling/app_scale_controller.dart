import 'dart:async';

import 'package:flutter/foundation.dart';

import '../storage/token_storage.dart';
import 'app_scale_settings.dart';

/// Holds the live scale state and debounces SharedPreferences writes.
class AppScaleController extends ChangeNotifier {
  AppScaleController(
    this._prefs, {
    AppScaleSettings? initialSettings,
  }) : _settings = initialSettings ??
            AppScaleSettings.sanitized(
              fontScale: _prefs.readScaleFont(),
              uiScale: _prefs.readScaleUi(),
              followSystemFont: _prefs.readScaleFollowSystem(),
            );

  final AppPreferencesStorage _prefs;
  AppScaleSettings _settings;
  Timer? _persistTimer;
  bool _dirty = false;

  AppScaleSettings get settings => _settings;

  void setFontScale(double value) {
    final next = _settings.copyWith(fontScale: value);
    _apply(next);
  }

  void setUiScale(double value) {
    final next = _settings.copyWith(uiScale: value);
    _apply(next);
  }

  void setFollowSystemFont(bool value) {
    final next = _settings.copyWith(followSystemFont: value);
    _apply(next);
  }

  void reset() {
    _apply(AppScaleSettings.defaults);
  }

  void _apply(AppScaleSettings next) {
    if (next == _settings) return;
    _settings = next;
    _dirty = true;
    notifyListeners();
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 200), () {
      unawaited(flush());
    });
  }

  Future<void> flush() async {
    _persistTimer?.cancel();
    _persistTimer = null;
    if (!_dirty) return;
    _dirty = false;
    final snapshot = _settings;
    await _prefs.writeScaleFont(snapshot.fontScale);
    await _prefs.writeScaleUi(snapshot.uiScale);
    await _prefs.writeScaleFollowSystem(snapshot.followSystemFont);
  }

  @override
  void dispose() {
    _persistTimer?.cancel();
    if (_dirty) {
      final snapshot = _settings;
      unawaited(
        Future.wait([
          _prefs.writeScaleFont(snapshot.fontScale),
          _prefs.writeScaleUi(snapshot.uiScale),
          _prefs.writeScaleFollowSystem(snapshot.followSystemFont),
        ]),
      );
    }
    super.dispose();
  }
}
