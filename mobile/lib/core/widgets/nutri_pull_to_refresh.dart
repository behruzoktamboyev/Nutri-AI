import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Immutable state snapshot exposed by [NutriPullToRefresh] during pull,
/// active refresh, and brief settle completion.
@immutable
class PullRefreshState {
  const PullRefreshState({
    this.pullProgress = 0,
    this.refreshing = false,
    this.justCompleted = false,
    this.spinValue = 0,
    this.pulseValue = 0,
  });

  static const idle = PullRefreshState();

  /// Pull tension in `[0.0, 1.0]` before release.
  final double pullProgress;

  /// Whether [NutriPullToRefresh.onRefresh] is currently running.
  final bool refreshing;

  /// Brief settle window (`~420ms`) right after refresh completes.
  final bool justCompleted;

  /// Continuous `[0.0, 1.0)` orbital loop phase while [refreshing] is true.
  final double spinValue;

  /// Smooth `[0.0, 1.0]` breathing wave while [refreshing] is true.
  final double pulseValue;

  bool get isActive => pullProgress > 0 || refreshing || justCompleted;
}

/// Tactile pull-to-refresh wrapper without Material's dropdown spinner circle.
///
/// Designed so outer card frames stay stationary while internal circular
/// status rings and numeric readouts respond to pull tension and refresh state.
class NutriPullToRefresh extends StatefulWidget {
  const NutriPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.builder,
    this.triggerDistance = 72,
    this.showTopHairline = false,
  });

  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, PullRefreshState state) builder;
  final double triggerDistance;

  /// Enables a razor-thin (`2.5px`) gradient progress/shimmer bar along the
  /// top edge — ideal for screens without a calorie circle status bar.
  final bool showTopHairline;

  @override
  State<NutriPullToRefresh> createState() => _NutriPullToRefreshState();
}

class _NutriPullToRefreshState extends State<NutriPullToRefresh>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loopController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  Timer? _settleTimer;
  double _pull = 0;
  bool _refreshing = false;
  bool _justCompleted = false;
  bool _armedHaptic = false;

  @override
  void dispose() {
    _settleTimer?.cancel();
    _loopController.dispose();
    super.dispose();
  }

  Future<void> _triggerRefresh() async {
    if (_refreshing) return;
    _settleTimer?.cancel();
    setState(() {
      _refreshing = true;
      _justCompleted = false;
      _pull = widget.triggerDistance;
    });
    _loopController.repeat();

    final startedAt = DateTime.now();
    try {
      await widget.onRefresh();
    } finally {
      // Ensure ultra-fast local/cached refreshes still give a clean orbital beat.
      final elapsed = DateTime.now().difference(startedAt);
      const minVisualBeat = Duration(milliseconds: 420);
      if (elapsed < minVisualBeat) {
        await Future<void>.delayed(minVisualBeat - elapsed);
      }
      if (mounted) {
        _loopController.stop();
        _loopController.reset();
        HapticFeedback.lightImpact();
        setState(() {
          _refreshing = false;
          _justCompleted = true;
          _pull = 0;
          _armedHaptic = false;
        });
        _settleTimer = Timer(const Duration(milliseconds: 460), () {
          if (!mounted) return;
          setState(() => _justCompleted = false);
        });
      }
    }
  }

  void _updatePull(double next) {
    final clamped = next.clamp(0.0, widget.triggerDistance * 1.35);
    if (clamped >= widget.triggerDistance && !_armedHaptic) {
      _armedHaptic = true;
      HapticFeedback.mediumImpact();
    } else if (clamped < widget.triggerDistance) {
      _armedHaptic = false;
    }
    if ((clamped - _pull).abs() > 0.6) {
      setState(() => _pull = clamped);
    }
  }

  bool _onScrollNotification(ScrollNotification n) {
    if (_refreshing || n.metrics.axis != Axis.vertical) return false;

    if (n is OverscrollNotification && n.overscroll < 0) {
      _updatePull(_pull + (-n.overscroll * 0.55));
    } else if (n is ScrollUpdateNotification) {
      if (n.metrics.pixels < 0) {
        if (n.dragDetails != null) {
          _updatePull(-n.metrics.pixels * 0.85);
        } else if (_pull >= widget.triggerDistance) {
          unawaited(_triggerRefresh());
        } else {
          _updatePull(-n.metrics.pixels * 0.85);
        }
      } else if (_pull > 0 && n.dragDetails == null) {
        setState(() {
          _pull = 0;
          _armedHaptic = false;
        });
      }
    } else if (n is UserScrollNotification &&
        n.direction.name == 'idle' &&
        _pull >= widget.triggerDistance) {
      unawaited(_triggerRefresh());
    } else if (n is ScrollEndNotification) {
      if (_pull >= widget.triggerDistance) {
        unawaited(_triggerRefresh());
      } else if (_pull > 0) {
        setState(() {
          _pull = 0;
          _armedHaptic = false;
        });
      }
    }
    return false;
  }

  PullRefreshState _currentState() {
    final progress = (_pull / widget.triggerDistance).clamp(0.0, 1.0);
    final spin = _loopController.value;
    final pulse = 0.5 - 0.5 * math.cos(spin * 2 * math.pi);
    return PullRefreshState(
      pullProgress: progress,
      refreshing: _refreshing,
      justCompleted: _justCompleted,
      spinValue: spin,
      pulseValue: pulse,
    );
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: AnimatedBuilder(
        animation: _loopController,
        builder: (context, _) {
          final state = _currentState();
          final child = widget.builder(context, state);
          if (!widget.showTopHairline || !state.isActive) {
            return child;
          }
          return Stack(
            children: [
              child,
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: _AuroraTopHairline(state: state),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Applies subtle pull/refresh motion strictly to numeric text blocks inside
/// stationary cards, leaving outer card containers completely locked.
class PullMetricMotion extends StatelessWidget {
  const PullMetricMotion({
    super.key,
    required this.state,
    required this.child,
    this.maxOffset = 5.0,
    this.minScale = 0.94,
  });

  final PullRefreshState state;
  final Widget child;
  final double maxOffset;
  final double minScale;

  @override
  Widget build(BuildContext context) {
    final double offsetY;
    final double scale;
    final double opacity;

    if (state.refreshing) {
      offsetY = maxOffset * 0.65;
      scale = minScale + ((1.0 - minScale) * 0.35 * state.pulseValue);
      opacity = 0.38 + (0.34 * state.pulseValue);
    } else if (state.pullProgress > 0) {
      final t = Curves.easeOut.transform(state.pullProgress);
      offsetY = maxOffset * t;
      scale = 1.0 - ((1.0 - minScale) * t);
      opacity = (1.0 - (0.58 * t)).clamp(0.40, 1.0);
    } else {
      offsetY = 0;
      scale = 1.0;
      opacity = 1.0;
    }

    return AnimatedContainer(
      duration: state.pullProgress > 0 && !state.refreshing
          ? const Duration(milliseconds: 40)
          : const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      transform: Matrix4.identity()
        ..translateByDouble(0, offsetY, 0, 1)
        ..scaleByDouble(scale, scale, 1, 1),
      transformAlignment: Alignment.center,
      child: Opacity(
        opacity: opacity,
        child: child,
      ),
    );
  }
}

class _AuroraTopHairline extends StatelessWidget {
  const _AuroraTopHairline({required this.state});

  final PullRefreshState state;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      height: 3,
      child: CustomPaint(
        painter: _AuroraHairlinePainter(
          state: state,
          primary: colors.primary,
          accent: AppPalette.accent,
        ),
      ),
    );
  }
}

class _AuroraHairlinePainter extends CustomPainter {
  const _AuroraHairlinePainter({
    required this.state,
    required this.primary,
    required this.accent,
  });

  final PullRefreshState state;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    if (w <= 0) return;

    if (state.refreshing) {
      final sweepX = -0.35 + (state.spinValue * 1.7);
      final rect = Offset.zero & size;
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment(sweepX - 0.35, 0),
          end: Alignment(sweepX + 0.35, 0),
          colors: [
            primary.withValues(alpha: 0.08),
            primary,
            accent,
            Colors.white.withValues(alpha: 0.9),
            primary,
            primary.withValues(alpha: 0.08),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, paint);
      return;
    }

    if (state.justCompleted) {
      final rect = Offset.zero & size;
      canvas.drawRect(
        rect,
        Paint()..color = primary.withValues(alpha: 0.55),
      );
      return;
    }

    final span = w * state.pullProgress;
    if (span <= 0) return;
    final left = (w - span) / 2;
    final rect = Rect.fromLTWH(left, 0, span, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [primary, accent, primary],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraHairlinePainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.primary != primary ||
        oldDelegate.accent != accent;
  }
}
