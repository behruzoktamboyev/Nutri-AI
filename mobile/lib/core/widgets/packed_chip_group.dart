import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../scaling/app_scale_tokens.dart';
import '../theme/app_colors.dart';

class PackedChipOption {
  const PackedChipOption({
    required this.id,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final String label;
  final bool selected;
  final VoidCallback onTap;
}

/// Greedy first-fit-decreasing chip packer that measures the real rendered
/// width of every localized label and selected checkmark.
class PackedChipGroup extends StatelessWidget {
  const PackedChipGroup({
    super.key,
    required this.options,
    this.pinnedFirstId,
    this.pinnedLastId,
    this.spacing = 6,
    this.runSpacing = 6,
    this.labelStyle,
  });

  final List<PackedChipOption> options;
  final String? pinnedFirstId;
  final String? pinnedLastId;
  final double spacing;
  final double runSpacing;
  final TextStyle? labelStyle;

  static const double _horizontalPadding = 10;
  static const double _verticalPadding = 7;
  static const double _borderWidth = 1;
  static const double _checkSize = 14;
  static const double _checkGap = 4;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final effectiveStyle = (labelStyle ?? textTheme.labelMedium)?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          height: 1.15,
        ) ??
        const TextStyle(
            fontSize: 12, fontWeight: FontWeight.w500, height: 1.15);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final sc = context.sc;
    final horizontalPadding = sc.gap(_horizontalPadding);
    final verticalPadding = sc.gap(_verticalPadding);
    final borderWidth = sc.stroke(_borderWidth);
    final checkSize = sc.s(_checkSize, min: 13, max: 18);
    final checkGap = sc.gap(_checkGap);
    final effectiveSpacing = sc.gap(spacing);
    final effectiveRunSpacing = sc.gap(runSpacing);

    double measure(PackedChipOption option) {
      final painter = TextPainter(
        text: TextSpan(text: option.label, style: effectiveStyle),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final checkWidth = option.selected ? checkSize + checkGap : 0.0;
      return painter.width.ceilToDouble() +
          (horizontalPadding * 2) +
          (borderWidth * 2) +
          checkWidth +
          2;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final measured = <_MeasuredChip>[];
        for (final option in options) {
          measured.add(
            _MeasuredChip(
              option: option,
              width: math.min(measure(option), maxWidth),
            ),
          );
        }
        if (measured.isEmpty) return const SizedBox.shrink();

        final pinnedFirst = pinnedFirstId == null
            ? null
            : measured
                .where((item) => item.option.id == pinnedFirstId)
                .firstOrNull;
        final pinnedLast = pinnedLastId == null
            ? null
            : measured
                .where((item) => item.option.id == pinnedLastId)
                .firstOrNull;
        final middle = measured
            .where(
              (item) =>
                  item.option.id != pinnedFirstId &&
                  item.option.id != pinnedLastId,
            )
            .toList()
          ..sort((a, b) => b.width.compareTo(a.width));

        final rows = <List<_MeasuredChip>>[];
        double rowWidth(List<_MeasuredChip> row) {
          if (row.isEmpty) return 0;
          var width = 0.0;
          for (final item in row) {
            width += item.width;
          }
          width += effectiveSpacing * (row.length - 1);
          return width;
        }

        void addToFirstFit(_MeasuredChip item) {
          for (final row in rows) {
            final nextWidth = rowWidth(row) + effectiveSpacing + item.width;
            if (nextWidth <= maxWidth + 0.5) {
              row.add(item);
              return;
            }
          }
          rows.add([item]);
        }

        if (pinnedFirst != null) rows.add([pinnedFirst]);
        for (final item in middle) {
          addToFirstFit(item);
        }
        if (pinnedLast != null) {
          addToFirstFit(pinnedLast);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) SizedBox(height: effectiveRunSpacing),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = 0; j < rows[i].length; j++) ...[
                    if (j > 0) SizedBox(width: effectiveSpacing),
                    _MeasuredChipView(
                      item: rows[i][j],
                      labelStyle: effectiveStyle,
                      horizontalPadding: horizontalPadding,
                      verticalPadding: verticalPadding,
                      borderWidth: borderWidth,
                      checkSize: checkSize,
                      checkGap: checkGap,
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _MeasuredChip {
  const _MeasuredChip({required this.option, required this.width});

  final PackedChipOption option;
  final double width;
}

class _MeasuredChipView extends StatelessWidget {
  const _MeasuredChipView({
    required this.item,
    required this.labelStyle,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.borderWidth,
    required this.checkSize,
    required this.checkGap,
  });

  final _MeasuredChip item;
  final TextStyle labelStyle;
  final double horizontalPadding;
  final double verticalPadding;
  final double borderWidth;
  final double checkSize;
  final double checkGap;

  @override
  Widget build(BuildContext context) {
    final option = item.option;
    final selected = option.selected;
    final colors = context.colors;
    final background = selected ? colors.primaryContainer : colors.surface;
    final foreground = selected ? colors.onPrimaryContainer : colors.onSurface;
    final borderColor =
        selected ? colors.primary : colors.outline.withValues(alpha: 0.55);
    return SizedBox(
      width: item.width,
      child: Material(
        color: background,
        shape: StadiumBorder(
          side: BorderSide(color: borderColor, width: borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: option.onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Icon(
                    Icons.check_rounded,
                    size: checkSize,
                    color: colors.primary,
                  ),
                  SizedBox(width: checkGap),
                ],
                Expanded(
                  child: Text(
                    option.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: labelStyle.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
