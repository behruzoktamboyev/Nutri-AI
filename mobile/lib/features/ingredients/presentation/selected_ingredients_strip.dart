import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/scaling/app_scale_tokens.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/ingredient.dart';

class SelectedIngredientsStrip extends StatelessWidget {
  const SelectedIngredientsStrip({
    super.key,
    required this.selected,
    required this.unmatchedTerms,
    required this.onRemove,
    required this.onClear,
  });

  final List<Ingredient> selected;
  final List<String> unmatchedTerms;
  final ValueChanged<Ingredient> onRemove;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    final sc = context.sc;
    if (selected.isEmpty && unmatchedTerms.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      color: colors.surface,
      padding: EdgeInsets.fromLTRB(
        sc.gap(12),
        sc.gap(6),
        sc.gap(12),
        sc.gap(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.ingredientsSelectedCount('${selected.length}'),
                  style: text.labelLarge,
                ),
              ),
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.symmetric(horizontal: sc.gap(8)),
                ),
                child: Text(l10n.ingredientsClearSelection),
              ),
            ],
          ),
          if (selected.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var index = 0; index < selected.length; index++) ...[
                    if (index > 0) SizedBox(width: sc.gap(6)),
                    InputChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        selected[index].name(context.languageCode),
                        overflow: TextOverflow.ellipsis,
                      ),
                      onDeleted: () => onRemove(selected[index]),
                    ),
                  ],
                ],
              ),
            ),
          if (unmatchedTerms.isNotEmpty) ...[
            SizedBox(height: sc.gap(4)),
            Text(
              l10n.ingredientsUnmatchedTitle,
              style: text.labelSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: sc.gap(2)),
            Wrap(
              spacing: sc.gap(6),
              runSpacing: sc.gap(4),
              children: unmatchedTerms
                  .map(
                    (term) => Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(term),
                      backgroundColor:
                          colors.surfaceContainerHighest.withValues(alpha: 0.7),
                    ),
                  )
                  .toList(),
            ),
            Text(
              l10n.ingredientsUnmatchedHint,
              style: text.labelSmall?.copyWith(color: context.nutri.muted),
            ),
          ],
        ],
      ),
    );
  }
}
