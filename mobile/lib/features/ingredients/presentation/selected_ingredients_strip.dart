import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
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
    if (selected.isEmpty && unmatchedTerms.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      color: colors.surface,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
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
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(l10n.ingredientsClearSelection),
              ),
            ],
          ),
          if (selected.isNotEmpty)
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: selected.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final ingredient = selected[index];
                  return InputChip(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text(
                      ingredient.name(context.languageCode),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onDeleted: () => onRemove(ingredient),
                  );
                },
              ),
            ),
          if (unmatchedTerms.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              l10n.ingredientsUnmatchedTitle,
              style: text.labelSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: unmatchedTerms
                  .map(
                    (term) => Chip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
