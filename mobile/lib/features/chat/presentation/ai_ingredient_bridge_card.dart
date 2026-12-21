import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../ingredients/domain/ingredient_catalog.dart';
import '../domain/ai_action.dart';

class AiIngredientBridgeCard extends StatelessWidget {
  const AiIngredientBridgeCard({
    super.key,
    required this.action,
    required this.onOpenIngredients,
  });

  final AiAction action;
  final VoidCallback onOpenIngredients;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    final ingredients = action.ingredientIds
        .map(IngredientCatalog.byId)
        .whereType<Ingredient>()
        .toList();
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.86,
      ),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.eco_outlined, size: 18, color: colors.primary),
              const SizedBox(width: 8),
              Text(l10n.aiIngredientBridgeTitle, style: text.titleSmall),
            ],
          ),
          const SizedBox(height: 8),
          if (ingredients.isEmpty)
            Text(
              l10n.aiIngredientBridgeNoMatch,
              style: text.bodySmall?.copyWith(color: context.nutri.muted),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ingredients
                  .map(
                    (ingredient) => Chip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: Text(ingredient.name(context.languageCode)),
                    ),
                  )
                  .toList(),
            ),
          if (action.unmatched.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              l10n.aiIngredientBridgeUnmatched(action.unmatched.join(', ')),
              style: text.labelSmall?.copyWith(color: context.nutri.muted),
            ),
          ],
          if (ingredients.isNotEmpty || action.unmatched.isNotEmpty) ...[
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: onOpenIngredients,
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: Text(
                l10n.aiIngredientBridgeOpen('${ingredients.length}'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
