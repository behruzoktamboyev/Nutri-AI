import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A numeric readout where every digit lives on its own 3D cylinder.
///
/// Pulling down or refreshing spins the characters one at a time in a
/// left-to-right wave. Each cylinder repeats the *same* glyph around its
/// circumference, so the value never changes — it only loops itself with
/// depth blur and fading.
class KineticCylinderNumber extends StatefulWidget {
  const KineticCylinderNumber({
    super.key,
    required this.text,
    required this.style,
    this.pullProgress = 0,
    this.refreshing = false,
  });

  final String text;
  final TextStyle style;
  final double pullProgress;
  final bool refreshing;

  @override
  State<KineticCylinderNumber> createState() => _KineticCylinderNumberState();
}

class _KineticCylinderNumberState extends State<KineticCylinderNumber>
    with TickerProviderStateMixin {
  static const double _pullTicks = 10;
  static const Duration _charSpinDuration = Duration(milliseconds: 125);

  late final AnimationController _spinController;
  late final AnimationController _settleController;
  late final Listenable _repaint;

  double _pullTick = 0;
  double _spinBase = 0;
  int _spinDigits = 1;
  bool _settling = false;
  double _settleFrom = 0;
  double _settleTo = 0;

  TextStyle? _cachedStyle;
  TextScaler? _cachedScaler;
  double _digitWidth = 0;
  double _spaceWidth = 0;
  double _slotHeight = 0;

  final Map<String, TextPainter> _glyphCache = {};

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: _charSpinDuration * _spinDigits,
    );
    _settleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..addStatusListener(_onSettleStatus);
    _repaint = Listenable.merge([_spinController, _settleController]);
    if (widget.refreshing) {
      _startRefreshSpin();
    }
  }

  void _onSettleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _settling) {
      _settling = false;
      _pullTick = 0;
      _spinBase = 0;
      _settleFrom = 0;
      _settleTo = 0;
    }
  }

  int _digitCount(String value) {
    var count = 0;
    for (final code in value.codeUnits) {
      if (code >= 48 && code <= 57) count++;
    }
    return count;
  }

  void _startRefreshSpin() {
    final digits = math.max(_digitCount(widget.text), 1);
    _spinDigits = digits;
    final base = (_pullTick / digits).floorToDouble() * digits;
    _spinBase = base;
    _spinController.duration = _charSpinDuration * digits;
    _spinController.repeat();
  }

  void _stopRefreshSpinToRest() {
    _spinController.stop();
    final current = _spinBase + _spinController.value * _spinDigits;
    final target = current.ceilToDouble();
    final distance = target - current;
    if (distance <= 0.001) {
      _settling = false;
      _spinBase = 0;
      _pullTick = 0;
      return;
    }
    _settling = true;
    _settleFrom = current;
    _settleTo = target;
    _settleController.duration = Duration(
      milliseconds:
          (distance * _charSpinDuration.inMilliseconds).clamp(70, 180).round(),
    );
    _settleController.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant KineticCylinderNumber oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.text != oldWidget.text || widget.style != oldWidget.style) {
      _glyphCache.clear();
    }

    if (widget.refreshing) {
      if (!oldWidget.refreshing) {
        _settling = false;
        _settleController.stop();
        _startRefreshSpin();
      }
      return;
    }

    if (oldWidget.refreshing && !widget.refreshing) {
      _stopRefreshSpinToRest();
      return;
    }

    final target = widget.pullProgress.clamp(0.0, 1.0) * _pullTicks;
    if (target > 0.0001) {
      if (_settling) {
        _settling = false;
        _settleController.stop();
      }
      if (target.floor() != _pullTick.floor()) {
        HapticFeedback.selectionClick();
      }
      _pullTick = target;
    } else if (_pullTick > 0.0001) {
      final current = _pullTick;
      final targetTick = current.ceilToDouble();
      _pullTick = 0;
      final distance = targetTick - current;
      if (distance > 0.001) {
        _settling = true;
        _settleFrom = current;
        _settleTo = targetTick;
        _settleController.duration = Duration(
          milliseconds: (distance * _charSpinDuration.inMilliseconds)
              .clamp(70, 180)
              .round(),
        );
        _settleController.forward(from: 0);
      }
    }
  }

  double get _currentTick {
    if (_settling) {
      final curved = Curves.easeOutCubic.transform(_settleController.value);
      return _settleFrom + (_settleTo - _settleFrom) * curved;
    }
    if (widget.refreshing) {
      return _spinBase + _spinController.value * _spinDigits;
    }
    return _pullTick;
  }

  double _measureWidth(String text, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  double _measureHeight(String text, TextStyle style, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    return painter.height;
  }

  void _ensureMetrics(TextStyle style, TextScaler scaler) {
    if (_cachedStyle == style && _cachedScaler == scaler && _digitWidth > 0) {
      return;
    }
    if (_cachedStyle != style || _cachedScaler != scaler) {
      _glyphCache.clear();
    }
    var widestDigit = 0.0;
    for (var digit = 0; digit <= 9; digit++) {
      final width = _measureWidth('$digit', style, scaler);
      if (width > widestDigit) widestDigit = width;
    }
    final height = _measureHeight('0', style, scaler);
    _cachedStyle = style;
    _cachedScaler = scaler;
    _digitWidth = widestDigit + 0.4;
    _spaceWidth = _measureWidth(' ', style, scaler);
    final fontSize = style.fontSize ?? 32;
    _slotHeight = math.max(height * 1.30, fontSize * 1.26);
  }

  TextPainter _glyphPainter(String char, double alpha, double blurSigma) {
    final alphaBucket = (alpha * 16).round().clamp(1, 16);
    final blurBucket = (blurSigma * 1.6).round().clamp(0, 8);
    final key = '$char|$alphaBucket|$blurBucket';
    final cached = _glyphCache[key];
    if (cached != null) return cached;

    final baseColor = widget.style.color ?? Colors.white;
    final paint = Paint()
      ..color = baseColor.withValues(alpha: alphaBucket / 16)
      ..maskFilter = blurBucket > 0
          ? MaskFilter.blur(BlurStyle.normal, blurBucket / 1.6)
          : null;
    final style = widget.style.copyWith(foreground: paint);
    final painter = TextPainter(
      text: TextSpan(text: char, style: style),
      textDirection: TextDirection.ltr,
      textScaler: _cachedScaler ?? TextScaler.noScaling,
      maxLines: 1,
    )..layout();
    _glyphCache[key] = painter;
    return painter;
  }

  @override
  void dispose() {
    _spinController.dispose();
    _settleController.dispose();
    _glyphCache.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final scaler = MediaQuery.textScalerOf(context);
    _ensureMetrics(style, scaler);

    final chars = widget.text.runes.map(String.fromCharCode).toList();
    final digitTotal = _digitCount(widget.text);
    var ordinal = 0;
    var left = 0.0;
    final slots = <_CylinderSlot>[];
    for (final char in chars) {
      final code = char.codeUnitAt(0);
      final isDigit = code >= 48 && code <= 57;
      double width;
      if (isDigit) {
        width = _digitWidth;
        slots.add(
          _CylinderSlot(
            char: char,
            digit: true,
            ordinal: ordinal++,
            left: left,
            width: width,
          ),
        );
      } else if (char == ' ') {
        width = _spaceWidth;
      } else {
        width = _measureWidth(char, style, scaler);
        slots.add(
          _CylinderSlot(
            char: char,
            digit: false,
            ordinal: -1,
            left: left,
            width: width,
          ),
        );
      }
      left += width;
    }
    final totalWidth = math.max(left, 1.0);

    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(totalWidth, _slotHeight),
          painter: _CylinderNumberPainter(
            slots: slots,
            digitTotal: digitTotal,
            height: _slotHeight,
            text: widget.text,
            pullProgress: widget.pullProgress,
            refreshing: widget.refreshing,
            tickProvider: () => _currentTick,
            activityProvider: () =>
                widget.refreshing ||
                widget.pullProgress > 0.001 ||
                _settling ||
                _currentTick > 0.0001,
            glyphProvider: _glyphPainter,
            repaint: _repaint,
          ),
        ),
      ),
    );
  }
}

class _CylinderSlot {
  const _CylinderSlot({
    required this.char,
    required this.digit,
    required this.ordinal,
    required this.left,
    required this.width,
  });

  final String char;
  final bool digit;
  final int ordinal;
  final double left;
  final double width;
}

class _CylinderNumberPainter extends CustomPainter {
  _CylinderNumberPainter({
    required this.slots,
    required this.digitTotal,
    required this.height,
    required this.text,
    required this.pullProgress,
    required this.refreshing,
    required this.tickProvider,
    required this.activityProvider,
    required this.glyphProvider,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final List<_CylinderSlot> slots;
  final int digitTotal;
  final double height;
  final String text;
  final double pullProgress;
  final bool refreshing;
  final double Function() tickProvider;
  final bool Function() activityProvider;
  final TextPainter Function(String char, double alpha, double blurSigma)
      glyphProvider;

  static const double _stepAngle = math.pi / 3;

  @override
  void paint(Canvas canvas, Size size) {
    final tick = math.max(0.0, tickProvider());
    final active = activityProvider();
    final rect = Offset.zero & size;

    canvas.save();
    canvas.clipRect(rect);
    canvas.saveLayer(rect, Paint());

    for (final slot in slots) {
      if (slot.digit) {
        _paintDigit(
          canvas: canvas,
          slot: slot,
          tick: tick,
          active: active,
        );
      } else {
        _paintStatic(canvas, slot);
      }
    }

    final maskPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x00FFFFFF),
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF),
        ],
        stops: [0.0, 0.12, 0.88, 1.0],
      ).createShader(rect)
      ..blendMode = BlendMode.dstIn;
    canvas.drawRect(rect, maskPaint);
    canvas.restore();
    canvas.restore();
  }

  void _paintStatic(Canvas canvas, _CylinderSlot slot) {
    final painter = glyphProvider(slot.char, 1.0, 0);
    painter.paint(
      canvas,
      Offset(
        slot.left + (slot.width - painter.width) / 2,
        (height - painter.height) / 2,
      ),
    );
  }

  void _paintDigit({
    required Canvas canvas,
    required _CylinderSlot slot,
    required double tick,
    required bool active,
  }) {
    var rot = 0.0;
    var phase = 2.0;
    var rotating = false;
    if (digitTotal > 0) {
      final raw = tick - slot.ordinal;
      final wrapped = raw % digitTotal;
      phase = wrapped;
      if (wrapped < 1) {
        final eased = Curves.easeInOutCubic.transform(wrapped.clamp(0.0, 1.0));
        rot = eased * _stepAngle;
        rotating = eased > 0.001;
      }
    }
    if (rot >= _stepAngle) rot = 0;

    final cx = slot.left + slot.width / 2;
    final cy = height / 2;
    final glyphHeight = glyphProvider(slot.char, 1, 0).height;
    final radius = glyphHeight * 0.72;

    for (final k in const [-2, -1, 0, 1, 2]) {
      final angle = rot - k * _stepAngle;
      final cosA = math.cos(angle);
      if (cosA <= 0.06) continue;

      final isNeighbor = k != 0;
      double visibility;
      if (!isNeighbor) {
        visibility = 1.0;
      } else if (rotating) {
        visibility = 1.0;
      } else {
        visibility = active ? 0.30 : 0.0;
      }
      if (visibility <= 0.01) continue;

      final sinA = math.sin(angle);
      final depth = math.pow(cosA, 1.45).toDouble().clamp(0.0, 1.0);
      final fade = 0.08 + 0.92 * depth;

      final speedBlur =
          rotating ? math.sin(math.pi * phase.clamp(0.0, 1.0)) * 1.9 : 0.0;
      final blurSigma = (sinA.abs() * 2.4 + speedBlur) * (0.75 + 0.25 * depth);
      final alpha = (visibility * fade).clamp(0.0, 1.0);

      final painter = glyphProvider(slot.char, alpha, blurSigma);
      final perspective =
          1 / (1 + (1 - cosA) * 0.22); // subtle depth shrink near horizons
      final scaleY = cosA * perspective;

      canvas.save();
      canvas.translate(cx, cy + radius * sinA);
      canvas.scale(perspective, scaleY);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CylinderNumberPainter oldDelegate) {
    return oldDelegate.text != text ||
        oldDelegate.pullProgress != pullProgress ||
        oldDelegate.refreshing != refreshing ||
        oldDelegate.height != height ||
        oldDelegate.digitTotal != digitTotal ||
        oldDelegate.slots.length != slots.length;
  }
}
