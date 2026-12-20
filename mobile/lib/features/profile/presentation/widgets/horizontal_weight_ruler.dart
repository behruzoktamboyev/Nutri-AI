import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';

/// Combined horizontal sliding scale ruler + numbered ring indicator picker
/// supporting `0.1 kg` steps cleanly in both light and AMOLED dark modes.
class HorizontalWeightRulerPicker extends StatefulWidget {
  const HorizontalWeightRulerPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 35.0,
    this.max = 200.0,
    this.unit = 'kg',
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final String unit;

  @override
  State<HorizontalWeightRulerPicker> createState() =>
      _HorizontalWeightRulerPickerState();
}

class _HorizontalWeightRulerPickerState
    extends State<HorizontalWeightRulerPicker> {
  static const double _tickSpacing = 12.0;
  static const int _stepsPerKg = 10; // 0.1 kg precision

  late final ScrollController _scrollController;
  bool _programmaticScroll = false;
  int _lastWholeKg = -1;

  int get _totalSteps => ((widget.max - widget.min) * _stepsPerKg).round();

  double _offsetForValue(double weight) {
    final clamped = weight.clamp(widget.min, widget.max);
    return ((clamped - widget.min) * _stepsPerKg) * _tickSpacing;
  }

  double _valueForOffset(double offset) {
    final step = (offset / _tickSpacing).round().clamp(0, _totalSteps);
    final raw = widget.min + (step / _stepsPerKg);
    return double.parse(raw.toStringAsFixed(1));
  }

  @override
  void initState() {
    super.initState();
    _lastWholeKg = widget.value.round();
    _scrollController = ScrollController(
      initialScrollOffset: _offsetForValue(widget.value),
    );
  }

  @override
  void didUpdateWidget(covariant HorizontalWeightRulerPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value - widget.value).abs() >= 0.09 &&
        _scrollController.hasClients) {
      final targetOffset = _offsetForValue(widget.value);
      if ((_scrollController.offset - targetOffset).abs() > _tickSpacing * 0.8) {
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
    final next = double.parse(
      (widget.value + delta).clamp(widget.min, widget.max).toStringAsFixed(1),
    );
    HapticFeedback.selectionClick();
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pointerColor = isDark ? const Color(0xFFFF7A45) : const Color(0xFFE8612D);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outline.withValues(alpha: 0.45)),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: colors.onSurface.withValues(alpha: 0.05),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                onPressed: widget.value > widget.min ? () => _stepBy(-0.5) : null,
                icon: const Icon(Icons.remove_rounded, size: 20),
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 14),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: widget.value.toStringAsFixed(1),
                      style: text.displaySmall?.copyWith(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    TextSpan(
                      text: ' ${widget.unit}',
                      style: text.titleMedium?.copyWith(
                        color: context.nutri.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              IconButton.filledTonal(
                onPressed: widget.value < widget.max ? () => _stepBy(0.5) : null,
                icon: const Icon(Icons.add_rounded, size: 20),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 92,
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
                          if ((next - widget.value).abs() >= 0.05) {
                            final whole = next.round();
                            if (whole != _lastWholeKg) {
                              _lastWholeKg = whole;
                              HapticFeedback.selectionClick();
                            }
                            widget.onChanged(next);
                          }
                        } else if (notification is ScrollEndNotification &&
                            _scrollController.hasClients) {
                          final snappedOffset =
                              _offsetForValue(_valueForOffset(_scrollController.offset));
                          if ((snappedOffset - _scrollController.offset).abs() > 0.5) {
                            _programmaticScroll = true;
                            _scrollController
                                .animateTo(
                                  snappedOffset,
                                  duration: const Duration(milliseconds: 110),
                                  curve: Curves.easeOut,
                                )
                                .whenComplete(() => _programmaticScroll = false);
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
                        itemExtent: _tickSpacing,
                        itemBuilder: (context, index) {
                          final stepValue = widget.min + (index / _stepsPerKg);
                          final isWhole = index % _stepsPerKg == 0;
                          final isHalf = index % 5 == 0 && !isWhole;
                          final wholeNum = stepValue.round();
                          final isSelected =
                              (stepValue - widget.value).abs() < 0.06;

                          return SizedBox(
                            width: _tickSpacing,
                            child: OverflowBox(
                              maxWidth: 44,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (isWhole)
                                    Container(
                                      width: 34,
                                      height: 30,
                                      alignment: Alignment.center,
                                      decoration: (wholeNum - widget.value).abs() < 0.5
                                          ? BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: colors.outline,
                                                width: 1.4,
                                              ),
                                              color: colors.surfaceContainerHighest
                                                  .withValues(alpha: 0.45),
                                            )
                                          : null,
                                      child: Text(
                                        '$wholeNum',
                                        style: TextStyle(
                                          fontSize: isSelected ? 15 : 13,
                                          fontWeight: isSelected
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? pointerColor
                                              : context.nutri.muted,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    const SizedBox(height: 30),
                                  const SizedBox(height: 6),
                                  Container(
                                    width: isWhole ? 2.0 : 1.2,
                                    height: isWhole ? 34 : (isHalf ? 22 : 13),
                                    decoration: BoxDecoration(
                                      color: isWhole
                                          ? colors.onSurface.withValues(alpha: 0.72)
                                          : colors.outline.withValues(alpha: 0.65),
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
                    // Edge fades
                    IgnorePointer(
                      child: Row(
                        children: [
                          Container(
                            width: 36,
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
                            width: 36,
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
                    // Center target pointer line
                    IgnorePointer(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 3,
                          height: 46,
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
      ),
    );
  }
}
