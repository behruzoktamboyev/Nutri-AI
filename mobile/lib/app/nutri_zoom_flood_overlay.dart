import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'nutri_logo_paths.g.dart';

/// Controls when the native vector zoom-flood reveal plays.
enum NutriZoomTrigger {
  /// Plays on every cold start AND right when the first-launch intro video
  /// ends, is skipped, or errors/times out.
  everyColdStartAndAfterIntro,

  /// Plays only on cold starts after the first-launch intro has already been seen.
  returningColdStartsOnly,
}

/// Single top-level switch for launch-reveal behavior.
const NutriZoomTrigger kNutriZoomTrigger =
    NutriZoomTrigger.everyColdStartAndAfterIntro;

/// Exact solid palette traced from the real Nutri AI logo
/// (`mobile/assets/logo_mark.png`).
const Color kZoomBgColor = Color(0xFF000000);
const Color kZoomTileColor = Color(0xFF0C2C20);
const Color kZoomHeroFloodColor = Color(0xFF5DB389);
const Color kZoomLeafColor = Color(0xFF6BBB93);
const Color kZoomWhiteColor = Color(0xFFFFFFFF);

/// Normalized focal point inside the thickest solid leaf interior
/// (source pixel 326,270 on the 512x512 logo).
const double kZoomFocalX = 0.6367;
const double kZoomFocalY = 0.5273;
const double kZoomSolidCoreRadiusFraction = 35.0 / 512.0;

class _TracedVectorLayer {
  const _TracedVectorLayer(this.color, this.path);
  final Color color;
  final Path path;
}

void _addClosedCatmullRom(Path path, List<double> flat) {
  final n = flat.length ~/ 2;
  if (n < 3) return;
  double vx(int i) {
    final j = ((i % n) + n) % n;
    return flat[j * 2];
  }

  double vy(int i) {
    final j = ((i % n) + n) % n;
    return flat[j * 2 + 1];
  }

  path.moveTo(vx(0), vy(0));
  for (var i = 0; i < n; i++) {
    final x0 = vx(i - 1), y0 = vy(i - 1);
    final x1 = vx(i), y1 = vy(i);
    final x2 = vx(i + 1), y2 = vy(i + 1);
    final x3 = vx(i + 2), y3 = vy(i + 2);
    final c1x = x1 + (x2 - x0) / 6.0;
    final c1y = y1 + (y2 - y0) / 6.0;
    final c2x = x2 - (x3 - x1) / 6.0;
    final c2y = y2 - (y3 - y1) / 6.0;
    path.cubicTo(c1x, c1y, c2x, c2y, x2, y2);
  }
  path.close();
}

List<_TracedVectorLayer> _buildTracedLayers() {
  final result = <_TracedVectorLayer>[];
  for (final layer in kNutriLogoTracedLayers) {
    final path = Path()..fillType = PathFillType.evenOdd;
    for (final loop in layer.loops) {
      if (loop.length < 6) continue;
      path.moveTo(loop[0], loop[1]);
      for (var i = 2; i + 1 < loop.length; i += 2) {
        path.lineTo(loop[i], loop[i + 1]);
      }
      path.close();
    }
    for (final smooth in layer.smoothLoops) {
      _addClosedCatmullRom(path, smooth);
    }
    result.add(_TracedVectorLayer(Color(layer.color), path));
  }
  return result;
}

/// Pure deterministic launch-reveal painter (1950 ms normalized 0..1).
/// 100% flat solid fills; no blur, shaders, saveLayer, streaks or particles.
class NutriZoomFloodPainter extends CustomPainter {
  NutriZoomFloodPainter({
    required this.progress,
    this.skipEntryFade = false,
  });

  final double progress;
  final bool skipEntryFade;

  static const Duration duration = Duration(milliseconds: 1950);
  static const double totalMs = 1950.0;
  static const double rushStartMs = 760.0;
  static const double rushEndMs = 1380.0;
  static const double holdEndMs = 1480.0;
  static const double revealStartMs = 1480.0;
  static const double fullFloodMs = 1318.0; // rushStart + 0.90 * rush span

  static final List<_TracedVectorLayer> _layers = _buildTracedLayers();
  static const List<double> _layerLags = <double>[0.06, 0.0];

  static double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  static double _smoothstep(double t) {
    t = _clamp01(t);
    return t * t * (3 - 2 * t);
  }

  static double _criticallyDamped(double t) {
    t = _clamp01(t);
    const k = 6.2;
    final raw = 1 - (1 + k * t) * math.exp(-k * t);
    final max = 1 - (1 + k) * math.exp(-k);
    return raw / max;
  }

  static double _lerp(double a, double b, double p) => a + (b - a) * p;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final p = _clamp01(progress);
    final ms = p * totalMs;
    final w = size.width;
    final h = size.height;
    final shortest = math.min(w, h);
    final logoSize = (shortest * 0.28).clamp(96.0, 148.0).toDouble();

    final cx = w / 2.0;
    final cy = h / 2.0;
    final screenFocal = Offset(
      cx + (kZoomFocalX - 0.5) * logoSize,
      cy + (kZoomFocalY - 0.5) * logoSize,
    );

    final cornerDist = math.sqrt(w * w + h * h);
    final maxCornerDist = <Offset>[
      Offset.zero,
      Offset(w, 0),
      Offset(0, h),
      Offset(w, h),
    ].map((c) => (c - screenFocal).distance).reduce(math.max);

    final minSolidRadius = logoSize * kZoomSolidCoreRadiusFraction;
    final requiredFloodScale = (cornerDist / minSolidRadius) * 1.15;
    final peakScale = math.max(44.0, requiredFloodScale);

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // ---- Reveal phase: dissolve the solid flood directly over the live app.
    if (ms >= revealStartMs) {
      final revealP = _clamp01((ms - revealStartMs) / (totalMs - revealStartMs));
      final eased = Curves.easeOutCubic.transform(revealP);
      final alpha = 1.0 - eased;
      if (alpha > 0.001) {
        canvas.drawRect(
          Offset.zero & size,
          fillPaint..color = kZoomHeroFloodColor.withValues(alpha: alpha),
        );
      }
      return;
    }

    // ---- From 1318ms onward the screen is already 100% solid hero flood.
    if (ms >= fullFloodMs) {
      canvas.drawRect(
        Offset.zero & size,
        fillPaint..color = kZoomHeroFloodColor,
      );
      return;
    }

    // ---- Pre-flood backdrop matches native splash (#000000) exactly.
    canvas.drawRect(Offset.zero & size, fillPaint..color = kZoomBgColor);

    double opacity;
    double baseScale;
    double cornerRadius;

    if (ms < 560.0) {
      if (skipEntryFade) {
        opacity = 1.0;
        baseScale = 1.0;
      } else {
        opacity = _smoothstep(ms / 160.0);
        baseScale = _lerp(
          0.92,
          1.0,
          _criticallyDamped((ms - 160.0) / 400.0),
        );
      }
      cornerRadius = 0.24;
    } else if (ms < 760.0) {
      opacity = 1.0;
      final inhaleP =
          Curves.easeInOutCubic.transform((ms - 560.0) / 200.0);
      baseScale = _lerp(1.0, 0.89, inhaleP);
      cornerRadius = _lerp(0.24, 0.0, inhaleP);
    } else {
      opacity = 1.0;
      baseScale = 0.89;
      cornerRadius = 0.0;
    }

    final u = _clamp01((ms - rushStartMs) / (rushEndMs - rushStartMs));

    // Concentric solid hero plane expands behind the leading edge from u≈0.58.
    if (ms >= rushStartMs) {
      final floodU = _clamp01((u - 0.58) / (0.90 - 0.58));
      if (floodU > 0) {
        final fe = Curves.easeInOutCubic.transform(floodU);
        final radius = maxCornerDist * 1.08 * fe;
        canvas.drawCircle(
          screenFocal,
          radius,
          fillPaint..color = kZoomHeroFloodColor,
        );
      }
    }

    if (opacity <= 0.0001) return;

    double layerScale(double lag) {
      if (ms < rushStartMs) return baseScale;
      final lu = _clamp01(u + lag);
      final easing = math.pow(lu, 3.1).toDouble();
      return _lerp(0.89, peakScale, easing);
    }

    // ---- Dark rounded tile layer (leads slightly for depth parallax).
    final tileScale = layerScale(0.13);
    canvas.save();
    canvas.translate(screenFocal.dx, screenFocal.dy);
    canvas.scale(tileScale * logoSize);
    canvas.translate(-kZoomFocalX, -kZoomFocalY);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 1, 1),
        Radius.circular(cornerRadius),
      ),
      fillPaint..color = kZoomTileColor.withValues(alpha: opacity),
    );
    canvas.restore();

    // ---- Real traced leaf + white ribbon/star layers, crisp solid edges.
    for (var i = 0; i < _layers.length; i++) {
      final layer = _layers[i];
      final lag = i < _layerLags.length ? _layerLags[i] : 0.0;
      final scale = layerScale(lag);
      canvas.save();
      canvas.translate(screenFocal.dx, screenFocal.dy);
      canvas.scale(scale * logoSize);
      canvas.translate(-kZoomFocalX, -kZoomFocalY);
      canvas.drawPath(
        layer.path,
        fillPaint..color = layer.color.withValues(alpha: opacity),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant NutriZoomFloodPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.skipEntryFade != skipEntryFade;
  }
}

/// Wraps the live target app and plays the vector zoom-flood overlay on top of
/// it. The child is mounted and painted underneath from frame 0, so there is
/// never a black/white gap or route hitch.
class NutriZoomFloodOverlay extends StatefulWidget {
  const NutriZoomFloodOverlay({
    super.key,
    required this.child,
    this.playOnMount = true,
    this.skipEntryFade = false,
    this.onCompleted,
  });

  final Widget child;
  final bool playOnMount;
  final bool skipEntryFade;
  final VoidCallback? onCompleted;

  @override
  State<NutriZoomFloodOverlay> createState() => _NutriZoomFloodOverlayState();
}

class _NutriZoomFloodOverlayState extends State<NutriZoomFloodOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  bool _done = false;
  bool _brightnessCaptured = false;
  Brightness _appBrightness = Brightness.light;

  static const double _revealStartT = NutriZoomFloodPainter.revealStartMs /
      NutriZoomFloodPainter.totalMs;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      vsync: this,
      duration: NutriZoomFloodPainter.duration,
    );
    if (widget.playOnMount) {
      _enterOverlaySystemUi();
      _controller.addStatusListener(_onStatus);
      _controller.forward();
    } else {
      _done = true;
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _complete();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_brightnessCaptured) {
      _appBrightness = Theme.of(context).brightness;
      _brightnessCaptured = true;
    }
  }

  void _complete() {
    if (_done) return;
    if (mounted) {
      _appBrightness = Theme.of(context).brightness;
    }
    if (mounted) {
      setState(() => _done = true);
    } else {
      _done = true;
    }
    _restoreSystemUi();
    widget.onCompleted?.call();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    _restoreSystemUi();
    super.dispose();
  }

  void _enterOverlaySystemUi() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ));
  }

  void _restoreSystemUi() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    final dark = _appBrightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_done && _controller.value < _revealStartT) {
          _controller.forward(from: _revealStartT);
        }
      },
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = _controller.value;
          final ms = t * NutriZoomFloodPainter.totalMs;
          final revealP = _clamp01(
            (ms - NutriZoomFloodPainter.revealStartMs) /
                (NutriZoomFloodPainter.totalMs -
                    NutriZoomFloodPainter.revealStartMs),
          );
          final settle = Curves.easeOutCubic.transform(revealP);
          final childScale = 1.045 - 0.045 * settle;
          final interactive = ms >= NutriZoomFloodPainter.revealStartMs;
          return Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: kZoomBgColor),
              Transform.scale(scale: childScale, child: child),
              Positioned.fill(
                child: AbsorbPointer(
                  absorbing: !interactive,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: NutriZoomFloodPainter(
                        progress: t,
                        skipEntryFade: widget.skipEntryFade,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
