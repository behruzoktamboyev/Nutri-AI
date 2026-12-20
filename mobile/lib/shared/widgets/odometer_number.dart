import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Mechanical downward-rolling number counter ("dopamine odometer").
///
/// Renders only two [Text] layers per digit inside a tight [ClipRect] while
/// spinning downward through 3–4 full 0–9 cycles, with staggered left-to-right
/// lock-in and a soft vertical [ShaderMask] active only during motion.
class OdometerNumber extends StatefulWidget {
  const OdometerNumber({
    super.key,
    required this.value,
    this.style,
    this.replayKey = 0,
    this.duration = const Duration(milliseconds: 1000),
    this.minSpins = 3,
    this.maxSpins = 4,
    this.enableHaptic = false,
    this.replayOnValueChange = true,
    this.textAlign = TextAlign.start,
  });

  /// Formatted text containing digits (e.g. `'850'`, `'1 912'`, `'Oqsil 56%'`).
  final String value;
  final TextStyle? style;

  /// Incrementing this restarts the downward spin even if [value] is unchanged.
  final int replayKey;
  final Duration duration;
  final int minSpins;
  final int maxSpins;
  final bool enableHaptic;
  final bool replayOnValueChange;
  final TextAlign textAlign;

  @override
  State<OdometerNumber> createState() => _OdometerNumberState();
}

class _OdometerNumberState extends State<OdometerNumber>
    with SingleTickerProviderStateMixin {
  static const Curve _decelCurve = Cubic(0.16, 1.0, 0.3, 1.0);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _settled = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onStatus);
    _startSpin();
  }

  @override
  void didUpdateWidget(covariant OdometerNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    final keyChanged = oldWidget.replayKey != widget.replayKey;
    final valueChanged =
        widget.replayOnValueChange && oldWidget.value != widget.value;
    if (keyChanged || valueChanged) {
      _startSpin();
    }
  }

  void _startSpin() {
    _settled = false;
    _controller.forward(from: 0.0);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_settled) {
      _settled = true;
      if (widget.enableHaptic) {
        HapticFeedback.selectionClick();
      }
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  bool _isDigit(int codeUnit) => codeUnit >= 48 && codeUnit <= 57;

  Size _measureDigitSize(
    BuildContext context,
    TextStyle resolvedStyle,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: '8', style: resolvedStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return painter.size;
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style.merge(widget.style);
    final effectiveStyle = baseStyle.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (!_controller.isAnimating && _settled) {
      return Text(
        widget.value,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: widget.textAlign,
        style: effectiveStyle,
      );
    }

    final chars = widget.value.runes.toList();
    final digitIndices = <int>[];
    for (var i = 0; i < chars.length; i++) {
      if (_isDigit(chars[i])) digitIndices.add(i);
    }

    if (digitIndices.isEmpty) {
      return Text(
        widget.value,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: widget.textAlign,
        style: effectiveStyle,
      );
    }

    final digitSize = _measureDigitSize(context, effectiveStyle);
    final digitHeight = digitSize.height;
    final digitWidth = digitSize.width;
    final totalDigits = digitIndices.length;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final globalT = _controller.value;
        var digitOrdinal = 0;

        final row = Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < chars.length; i++)
              if (_isDigit(chars[i]))
                Builder(
                  builder: (context) {
                    final ord = digitOrdinal++;
                    final targetDigit = chars[i] - 48;
                    final ratio =
                        totalDigits <= 1 ? 1.0 : ord / (totalDigits - 1);
                    final delay = ratio * 0.16;
                    final localT =
                        ((globalT - delay) / (1.0 - delay)).clamp(0.0, 1.0);
                    final eased = _decelCurve.transform(localT);

                    final spins = (widget.minSpins +
                            (ratio * (widget.maxSpins - widget.minSpins))
                                .round())
                        .clamp(1, 8);
                    final startPhase = (ord * 3) % 10;
                    final totalSteps =
                        spins * 10 + ((targetDigit - startPhase + 10) % 10);

                    final step = (eased * totalSteps).clamp(
                      0.0,
                      totalSteps.toDouble(),
                    );
                    final base = step.floor();
                    final frac = step - base;
                    final outgoing = (startPhase + base) % 10;
                    final incoming = (outgoing + 1) % 10;
                    final digitMoving = localT < 1.0 && frac > 0.001;

                    Widget slot = SizedBox(
                      width: math.max(digitWidth, 4),
                      height: digitHeight,
                      child: ClipRect(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Transform.translate(
                              offset: Offset(0, frac * digitHeight),
                              child: Text(
                                '$outgoing',
                                maxLines: 1,
                                softWrap: false,
                                style: effectiveStyle,
                              ),
                            ),
                            if (digitMoving)
                              Transform.translate(
                                offset: Offset(0, (frac - 1.0) * digitHeight),
                                child: Text(
                                  '$incoming',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: effectiveStyle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );

                    if (digitMoving) {
                      slot = ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.12, 0.88, 1.0],
                          colors: [
                            Colors.transparent,
                            Colors.white,
                            Colors.white,
                            Colors.transparent,
                          ],
                        ).createShader(bounds),
                        child: slot,
                      );
                    }
                    return slot;
                  },
                )
              else
                Text(
                  String.fromCharCode(chars[i]),
                  maxLines: 1,
                  softWrap: false,
                  style: effectiveStyle,
                ),
          ],
        );

        return RepaintBoundary(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: widget.textAlign == TextAlign.center
                ? Alignment.center
                : Alignment.centerLeft,
            child: row,
          ),
        );
      },
    );
  }
}
