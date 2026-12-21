import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';

/// Combined horizontal sliding scale ruler + numbered ring indicator picker.
/// Supports weight (`0.1 kg` steps), height (`1 cm` steps), and a compact
/// side-by-side layout.
class HorizontalWeightRulerPicker extends StatefulWidget {
  const HorizontalWeightRulerPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 35.0,
    this.max = 200.0,
    this.unit = 'kg',
    this.step = 0.1,
    this.majorTickEvery = 1.0,
    this.stepButton = 0.5,
    this.decimals = 1,
    this.tickSpacing = 12.0,
    this.compact = false,
    this.framed = true,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final String unit;
  final double step;
  final double majorTickEvery;
  final double stepButton;
  final int decimals;
  final double tickSpacing;
  final bool compact;
  final bool framed;

  @override
  State<HorizontalWeightRulerPicker> createState() =>
      _HorizontalWeightRulerPickerState();
}

class _HorizontalWeightRulerPickerState
    extends State<HorizontalWeightRulerPicker> {
  late final ScrollController _scrollController;
  bool _programmaticScroll = false;
  int _lastWholeValue = -1;

  double get _effectiveStep => widget.step <= 0 ? 0.1 : widget.step;
  double get _effectiveTickSpacing =>
      widget.tickSpacing <= 0 ? 12.0 : widget.tickSpacing;
  int get _totalSteps =>
      ((widget.max - widget.min) / _effectiveStep).round().clamp(0, 1000000);
  int get _stepsPerMajor =>
      (widget.majorTickEvery / _effectiveStep).round().clamp(1, 1000000);
  int get _halfMajorEvery => _stepsPerMajor ~/ 2;

  double _roundValue(double value) {
    final factor = math.pow(10, widget.decimals).toDouble();
    return (value * factor).round() / factor;
  }

  double _offsetForValue(double value) {
    final clamped = value.clamp(widget.min, widget.max);
    return ((clamped - widget.min) / _effectiveStep) * _effectiveTickSpacing;
  }

  double _valueForOffset(double offset) {
    final stepIndex =
        (offset / _effectiveTickSpacing).round().clamp(0, _totalSteps);
    final raw = widget.min + (stepIndex * _effectiveStep);
    return _roundValue(raw);
  }

  String _formatDisplay(double value) {
    return widget.decimals <= 0
        ? value.round().toString()
        : value.toStringAsFixed(widget.decimals);
  }

  @override
  void initState() {
    super.initState();
    _lastWholeValue = widget.value.round();
    _scrollController = ScrollController(
      initialScrollOffset: _offsetForValue(widget.value),
    );
  }

  @override
  void didUpdateWidget(covariant HorizontalWeightRulerPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value - widget.value).abs() >= _effectiveStep * 0.9 &&
        _scrollController.hasClients) {
      final targetOffset = _offsetForValue(widget.value);
      if ((_scrollController.offset - targetOffset).abs() >
          _effectiveTickSpacing * 0.8) {
        _programmaticScroll = true;
        _scrollController
            .animateTo(
              targetOffset,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
            )
            .whenComplete(() => _programmaticScroll = false);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _stepBy(double delta) {
    final next = _roundValue(
      (widget.value + delta).clamp(widget.min, widget.max),
    );
    HapticFeedback.selectionClick();
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pointerColor =
        isDark ? const Color(0xFFFF7A45) : const Color(0xFFE8612D);
    final compact = widget.compact;

    final content = Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              onPressed: widget.value > widget.min
                  ? () => _stepBy(-widget.stepButton)
                  : null,
              icon: Icon(
                Icons.remove_rounded,
                size: compact ? 16 : 20,
              ),
              visualDensity: VisualDensity.compact,
              padding: compact ? EdgeInsets.zero : null,
              constraints: compact
                  ? const BoxConstraints.tightFor(width: 28, height: 28)
                  : null,
            ),
            SizedBox(width: compact ? 2 : 14),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: _formatDisplay(widget.value),
                        style: text.displaySmall?.copyWith(
                          fontSize: compact ? 24 : 40,
                          fontWeight: FontWeight.w800,
                          letterSpacing: compact ? -0.5 : -0.8,
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      TextSpan(
                        text: ' ${widget.unit}',
                        style: text.titleMedium?.copyWith(
                          fontSize: compact ? 11 : null,
                          color: context.nutri.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(width: compact ? 2 : 14),
            IconButton.filledTonal(
              onPressed: widget.value < widget.max
                  ? () => _stepBy(widget.stepButton)
                  : null,
              icon: Icon(
                Icons.add_rounded,
                size: compact ? 16 : 20,
              ),
              visualDensity: VisualDensity.compact,
              padding: compact ? EdgeInsets.zero : null,
              constraints: compact
                  ? const BoxConstraints.tightFor(width: 28, height: 28)
                  : null,
            ),
          ],
        ),
        SizedBox(height: compact ? 6 : 12),
        SizedBox(
          height: compact ? 68 : 92,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final halfWidth = constraints.maxWidth / 2;
              return Stack(
                alignment: Alignment.center,
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (_programmaticScroll) return false;
                      if (notification is ScrollUpdateNotification &&
                          _scrollController.hasClients) {
                        final next = _valueForOffset(_scrollController.offset);
                        if ((next - widget.value).abs() >=
                            _effectiveStep * 0.5) {
                          final whole = next.round();
                          if (whole != _lastWholeValue) {
                            _lastWholeValue = whole;
                            HapticFeedback.selectionClick();
                          }
                          widget.onChanged(next);
                        }
                      } else if (notification is ScrollEndNotification &&
                          _scrollController.hasClients) {
                        final snappedValue =
                            _valueForOffset(_scrollController.offset);
                        final snappedOffset = _offsetForValue(snappedValue);
                        if ((snappedOffset - _scrollController.offset).abs() >
                            0.5) {
                          _programmaticScroll = true;
                          _scrollController
                              .animateTo(
                                snappedOffset,
                                duration: const Duration(milliseconds: 110),
                                curve: Curves.easeOut,
                              )
                              .whenComplete(
                                () => _programmaticScroll = false,
                              );
                        }
                      }
                      return false;
                    },
                    child: ListView.builder(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: halfWidth),
                      itemCount: _totalSteps + 1,
                      itemExtent: _effectiveTickSpacing,
                      itemBuilder: (context, index) {
                        final stepValue = widget.min + (index * _effectiveStep);
                        final isMajor = index % _stepsPerMajor == 0;
                        final isHalf = !isMajor &&
                            _halfMajorEvery > 0 &&
                            index % _halfMajorEvery == 0;
                        final isSelectedTick =
                            (stepValue - widget.value).abs() <
                                _effectiveStep * 0.6;
                        final isNearestMajor =
                            (stepValue - widget.value).abs() <
                                widget.majorTickEvery * 0.51;

                        return SizedBox(
                          width: _effectiveTickSpacing,
                          child: OverflowBox(
                            maxWidth: compact ? 34 : 44,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (isMajor)
                                  Container(
                                    width: compact ? 26 : 34,
                                    height: compact ? 22 : 30,
                                    alignment: Alignment.center,
                                    decoration: isNearestMajor
                                        ? BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: colors.outline,
                                              width: 1.4,
                                            ),
                                            color: colors
                                                .surfaceContainerHighest
                                                .withValues(alpha: 0.45),
                                          )
                                        : null,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        _formatDisplay(stepValue),
                                        style: TextStyle(
                                          fontSize: compact
                                              ? (isSelectedTick ? 11 : 10)
                                              : (isSelectedTick ? 15 : 13),
                                          fontWeight: isSelectedTick
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: isSelectedTick
                                              ? pointerColor
                                              : context.nutri.muted,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  SizedBox(height: compact ? 22 : 30),
                                SizedBox(height: compact ? 4 : 6),
                                Container(
                                  width: isMajor ? 2.0 : 1.2,
                                  height: compact
                                      ? (isMajor ? 24 : (isHalf ? 16 : 10))
                                      : (isMajor ? 34 : (isHalf ? 22 : 13)),
                                  decoration: BoxDecoration(
                                    color: isMajor
                                        ? colors.onSurface.withValues(
                                            alpha: 0.72,
                                          )
                                        : colors.outline.withValues(
                                            alpha: 0.65,
                                          ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  IgnorePointer(
                    child: Row(
                      children: [
                        Container(
                          width: compact ? 12 : 36,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                colors.surface,
                                colors.surface.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: compact ? 12 : 36,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                colors.surface.withValues(alpha: 0.0),
                                colors.surface,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IgnorePointer(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: compact ? 2.5 : 3,
                        height: compact ? 34 : 46,
                        decoration: BoxDecoration(
                          color: pointerColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );

    if (!widget.framed) return content;

    return Container(
      padding: compact
          ? const EdgeInsets.fromLTRB(8, 10, 8, 10)
          : const EdgeInsets.fromLTRB(14, 18, 14, 16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(compact ? 18 : 22),
        border: Border.all(color: colors.outline.withValues(alpha: 0.45)),
        boxShadow: isDark || compact
            ? null
            : [
                BoxShadow(
                  color: colors.onSurface.withValues(alpha: 0.05),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: content,
    );
  }
}
