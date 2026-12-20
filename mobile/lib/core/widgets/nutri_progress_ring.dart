import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Circular progress ring that can show an animated refresh sweep.
///
/// Repaints are driven directly by the sweep [AnimationController] so parents
/// don't need to rebuild while the ring is animating.
class NutriProgressRing extends StatefulWidget {
  const NutriProgressRing({
    super.key,
    required this.progress,
    required this.size,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
    this.active = false,
    this.gradientColors,
    this.activityColor,
    this.showDial = false,
    this.showEndDot = false,
    this.child,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final bool active;
  final List<Color>? gradientColors;
  final Color? activityColor;
  final bool showDial;
  final bool showEndDot;
  final Widget? child;

  @override
  State<NutriProgressRing> createState() => _NutriProgressRingState();
}

class _NutriProgressRingState extends State<NutriProgressRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep;

  @override
  void initState() {
    super.initState();
    _sweep = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    if (widget.active) _sweep.repeat();
  }

  @override
  void didUpdateWidget(covariant NutriProgressRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_sweep.isAnimating) {
      _sweep.repeat();
    } else if (!widget.active && _sweep.isAnimating) {
      _sweep.stop();
      _sweep.value = 0;
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ring = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _NutriProgressRingPainter(
          progress: widget.progress,
          size: widget.size,
          strokeWidth: widget.strokeWidth,
          color: widget.color,
          trackColor: widget.trackColor,
          active: widget.active,
          gradientColors: widget.gradientColors,
          activityColor: widget.activityColor ?? widget.color,
          showDial: widget.showDial,
          showEndDot: widget.showEndDot,
          sweep: _sweep,
        ),
      ),
    );
    if (widget.child == null) return ring;
    return Stack(
      alignment: Alignment.center,
      children: [ring, widget.child!],
    );
  }
}

class _NutriProgressRingPainter extends CustomPainter {
  _NutriProgressRingPainter({
    required this.progress,
    required this.size,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
    required this.active,
    required this.gradientColors,
    required this.activityColor,
    required this.showDial,
    required this.showEndDot,
    required this.sweep,
  }) : super(repaint: sweep);

  final double progress;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final bool active;
  final List<Color>? gradientColors;
  final Color activityColor;
  final bool showDial;
  final bool showEndDot;
  final Animation<double> sweep;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final center = Offset(size / 2, size / 2);
    final radius =
        showDial ? (size - strokeWidth - 10) / 2 : (size - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (showDial) {
      canvas.drawCircle(
        center,
        radius + 7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.08),
      );
      canvas.drawCircle(
        center,
        radius - 9,
        Paint()
          ..style = PaintingStyle.fill
          ..color = Colors.white.withValues(alpha: 0.05),
      );

      final tickPaint = Paint()
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      const tickCount = 36;
      for (var i = 0; i < tickCount; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i / tickCount);
        final isMajor = i % 9 == 0;
        tickPaint.color = Colors.white.withValues(alpha: isMajor ? 0.28 : 0.10);
        final outer = radius + 6.5;
        final inner = radius + (isMajor ? 2.5 : 4.5);
        canvas.drawLine(
          Offset(center.dx + outer * math.cos(angle),
              center.dy + outer * math.sin(angle)),
          Offset(center.dx + inner * math.cos(angle),
              center.dy + inner * math.sin(angle)),
          tickPaint,
        );
      }
    }

    // Background track.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = trackColor,
    );

    final clamped = progress.clamp(0.0, 1.0);
    final sweepT = active ? sweep.value : 0.0;

    if (active) {
      final pulse = 0.5 + 0.5 * math.sin(sweepT * math.pi * 4);
      if (clamped > 0) {
        canvas.drawArc(
          rect,
          -math.pi / 2,
          2 * math.pi * clamped,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth + 6
            ..strokeCap = StrokeCap.round
            ..color = activityColor.withValues(alpha: 0.10 + 0.10 * pulse),
        );
      }
      final sweepAngle = sweepT * 2 * math.pi;
      const cometLength = math.pi * 0.62;
      canvas.drawArc(
        rect,
        -math.pi / 2 + sweepAngle,
        cometLength,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * 0.72
          ..strokeCap = StrokeCap.round
          ..color = activityColor.withValues(alpha: 0.62),
      );
      canvas.drawArc(
        rect,
        -math.pi / 2 + sweepAngle + 0.28,
        cometLength * 0.45,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * 0.42
          ..strokeCap = StrokeCap.round
          ..color = activityColor.withValues(alpha: 0.32),
      );
    }

    if (clamped > 0) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      if (gradientColors != null && gradientColors!.length >= 2) {
        final sweepAngle = 2 * math.pi * clamped;
        final gradient = SweepGradient(
          startAngle: 0,
          endAngle: sweepAngle.clamp(0.2, 2 * math.pi),
          colors: gradientColors!,
          transform: const GradientRotation(-math.pi / 2),
        );
        arcPaint.shader = gradient.createShader(rect);
      } else {
        arcPaint.color = color;
      }
      final arcSweep = 2 * math.pi * clamped;
      canvas.drawArc(rect, -math.pi / 2, arcSweep, false, arcPaint);

      if (showEndDot) {
        final endAngle = -math.pi / 2 + arcSweep;
        final dotCenter = Offset(
          center.dx + radius * math.cos(endAngle),
          center.dy + radius * math.sin(endAngle),
        );
        canvas.drawCircle(
          dotCenter,
          strokeWidth * 0.34,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NutriProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.size != size ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.active != active ||
        oldDelegate.gradientColors != gradientColors ||
        oldDelegate.activityColor != activityColor ||
        oldDelegate.showDial != showDial ||
        oldDelegate.showEndDot != showEndDot;
  }
}
