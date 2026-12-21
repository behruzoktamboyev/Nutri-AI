import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/labels.dart';
import '../domain/ai_action.dart';

class AiActionCard extends StatelessWidget {
  const AiActionCard({
    super.key,
    required this.action,
    required this.busy,
    this.onConfirm,
    this.onEdit,
    this.onDismiss,
    this.onUndo,
  });

  final AiAction action;
  final bool busy;
  final VoidCallback? onConfirm;
  final VoidCallback? onEdit;
  final VoidCallback? onDismiss;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    if (action.type == AiActionType.suggestIngredients) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    final isWater = action.type == AiActionType.logWater;
    final dismissed = action.status == AiActionStatus.dismissed;
    final logged = action.status == AiActionStatus.logged;

    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.86,
      ),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: logged
              ? colors.primary.withValues(alpha: 0.55)
              : colors.outline.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                isWater ? Icons.water_drop_outlined : Icons.restaurant_rounded,
                size: 18,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isWater ? l10n.aiActionWaterTitle : l10n.aiActionMealTitle,
                  style: text.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (dismissed) ...[
            Text(
              l10n.aiActionDismissed,
              style: text.bodySmall?.copyWith(color: context.nutri.muted),
            ),
          ] else if (isWater) ...[
            Text(
              context.nutrition.milliliters(action.amountMl ?? 0),
              style: text.titleMedium,
            ),
          ] else ...[
            if (action.mealSlot != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  mealSlotLabel(l10n, action.mealSlot!),
                  style: text.labelMedium?.copyWith(
                    color: context.nutri.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            for (final item in action.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        context.foodName(item.titleLatin),
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${context.nutrition.grams(item.weightG)} · '
                      '${context.nutrition.kcal(item.kcal)}',
                      style: text.labelSmall?.copyWith(
                        color: context.nutri.muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (action.failed && !logged && !dismissed) ...[
            const SizedBox(height: 6),
            Text(
              l10n.aiActionLogFailed,
              style: text.bodySmall?.copyWith(color: colors.error),
            ),
          ],
          if (!dismissed && !logged) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : onConfirm,
                    child: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.aiActionConfirm),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: l10n.aiActionEdit,
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
                IconButton(
                  tooltip: l10n.aiActionDismiss,
                  onPressed: busy ? null : onDismiss,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
          ] else if (logged) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.check_circle_rounded, size: 18, color: colors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isWater
                        ? '${l10n.aiActionWaterLogged} ✓'
                        : l10n.aiActionLogged,
                    style: text.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!isWater && onUndo != null)
                  TextButton(
                    onPressed: busy ? null : onUndo,
                    child: Text(l10n.aiActionUndo),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
