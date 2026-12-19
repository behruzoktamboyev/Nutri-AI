import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/diet_table.dart';

class DietTableBlockCard extends StatelessWidget {
  const DietTableBlockCard({
    super.key,
    required this.table,
    required this.recommended,
    required this.onTap,
  });

  final DietTable table;
  final bool recommended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Card(
      color: recommended ? context.colors.primaryContainer : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: recommended
                      ? context.colors.primary
                      : context.colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  table.code,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: recommended
                        ? context.colors.onPrimary
                        : context.colors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (recommended) ...[
                      AppPill(
                        label: l10n.dietTableAssignedToYou,
                        background: context.colors.primary,
                        foreground: context.colors.onPrimary,
                        icon: Icons.verified_rounded,
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(table.title, style: text.titleSmall),
                    const SizedBox(height: 3),
                    Text(
                      table.description,
                      style: text.bodySmall?.copyWith(
                        color: context.nutri.muted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: context.nutri.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DietTableMiniBlock extends StatelessWidget {
  const DietTableMiniBlock({
    super.key,
    required this.table,
    required this.recommended,
    required this.onTap,
  });

  final DietTable table;
  final bool recommended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 132,
      child: Material(
        color: recommended
            ? context.colors.primaryContainer
            : context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: recommended
                ? context.colors.primary
                : context.colors.outline,
            width: recommended ? 1.2 : 0.7,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      table.code,
                      style: text.titleSmall?.copyWith(
                        color: context.colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (recommended)
                      Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: context.colors.primary,
                        semanticLabel: l10n.dietTableRecommended,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Text(
                    table.title,
                    style: text.labelMedium?.copyWith(
                      color: context.colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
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

class DietTableInfoBlock extends StatelessWidget {
  const DietTableInfoBlock({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.background,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: context.colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: text.labelLarge),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: text.bodyMedium?.copyWith(height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
