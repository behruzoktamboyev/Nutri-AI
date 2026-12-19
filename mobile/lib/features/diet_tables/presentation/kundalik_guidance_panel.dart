import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/kundalik_models.dart';

class KundalikGuidancePanel extends StatelessWidget {
  const KundalikGuidancePanel({
    super.key,
    required this.data,
  });

  final KundalikData data;

  void _showWhy(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (scrollContext, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text(
                l10n.kundalikTableBadge(
                  data.table.id,
                  data.table.titleUz,
                ),
                style: text.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(data.table.summaryUz, style: text.bodyMedium),
              const SizedBox(height: 16),
              Text(l10n.kundalikWhy, style: text.titleSmall),
              const SizedBox(height: 8),
              ...data.assignmentReasons.map(
                (reason) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: AppPalette.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(reason, style: text.bodyMedium)),
                    ],
                  ),
                ),
              ),
              if (data.table.allowedMethods.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  "Ruxsat etilgan pishirish usullari: ${data.table.allowedMethods.join(', ')}",
                  style: text.bodySmall,
                ),
              ],
              if (data.table.bannedMethods.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  "Taqiqlangan usullar: ${data.table.bannedMethods.join(', ')}",
                  style: text.bodySmall?.copyWith(color: AppPalette.warning),
                ),
              ],
              if (data.table.clinicalNotesUz.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(data.table.clinicalNotesUz, style: text.bodySmall),
              ],
              const SizedBox(height: 12),
              Text(data.noticeUz, style: text.labelSmall),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final suggestions = data.suggestedMeals.isNotEmpty
        ? data.suggestedMeals
        : [
            for (final slot in data.mealSlots) ...slot.canEat,
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppPalette.primary, AppPalette.secondary],
              ),
            ),
            child: InkWell(
              onTap: () => _showWhy(context),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.kundalikTableBadge(
                              data.table.id,
                              data.table.titleUz,
                            ),
                            style: text.titleSmall?.copyWith(
                              color: AppPalette.onPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppPalette.onPrimary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.table.summaryUz,
                      style: text.labelSmall?.copyWith(
                        color: AppPalette.primaryContainer,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 7),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      AppPill(
                        label: data.verifiedByDietitian
                            ? "Dietolog tasdiqlagan"
                            : l10n.kundalikReviewPending,
                        background: data.verifiedByDietitian
                            ? AppPalette.accentContainer
                            : AppPalette.warningContainer,
                        foreground: data.verifiedByDietitian
                            ? AppPalette.secondary
                            : AppPalette.warning,
                        icon: data.verifiedByDietitian
                            ? Icons.verified_rounded
                            : Icons.schedule_rounded,
                      ),
                      if (data.targets['target_kcal'] != null)
                        AppPill(
                          label:
                              '${formatInt(data.targets['target_kcal'] as num)} kcal',
                          background: Colors.white.withValues(alpha: 0.14),
                          foreground: AppPalette.onPrimary,
                        ),
                      if (data.targets['water_ml'] != null)
                        AppPill(
                          label: formatMl(data.targets['water_ml'] as num),
                          background: Colors.white.withValues(alpha: 0.14),
                          foreground: AppPalette.onPrimary,
                          icon: Icons.water_drop_outlined,
                        ),
                    ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (data.needsDietitianReview) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppPalette.warningContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppPalette.warning.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.health_and_safety_outlined,
                      size: 18,
                      color: AppPalette.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.kundalikReviewNeeded,
                        style: text.titleSmall?.copyWith(
                          color: AppPalette.warning,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ...data.reviewReasons.map(
                  (reason) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '• $reason',
                      style: text.bodySmall?.copyWith(
                        color: AppPalette.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.kundalikSuggestedTitle,
                  style: text.titleSmall,
                ),
              ),
              Icon(
                Icons.swipe_vertical_rounded,
                size: 17,
                color: AppPalette.onSurfaceMuted,
              ),
            ],
          ),
          const SizedBox(height: 6),
          _SuggestedMealsDeck(items: suggestions),
        ],
        const SizedBox(height: 12),
        ...data.mealSlots.map(
          (slot) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _MealSlotCard(slot: slot),
          ),
        ),
        Text(
          data.noticeUz,
          style: text.labelSmall?.copyWith(color: AppPalette.onSurfaceMuted),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _FoodVerdictCard extends StatelessWidget {
  const _FoodVerdictCard({required this.result});

  final FoodCheckResult result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (background, foreground, icon) = switch (result.verdict) {
      'allowed' => (
          AppPalette.accentContainer,
          AppPalette.secondary,
          Icons.check_circle_rounded,
        ),
      'forbidden' => (
          AppPalette.errorContainer,
          AppPalette.error,
          Icons.block_rounded,
        ),
      _ => (
          AppPalette.warningContainer,
          AppPalette.warning,
          Icons.warning_amber_rounded,
        ),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${result.verdictLabelUz}'
                  '${result.matchedNameUz == null ? '' : ' · ${result.matchedNameUz}'}',
                  style: text.titleSmall?.copyWith(color: foreground),
                ),
              ),
            ],
          ),
          if (result.safePortionUz != null) ...[
            const SizedBox(height: 4),
            Text(
              'Xavfsiz porsiya: ${result.safePortionUz}',
              style: text.bodySmall?.copyWith(color: AppPalette.onSurface),
            ),
          ],
          ...result.reasons.map(
            (reason) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '• ${reason.reasonUz}',
                style: text.bodySmall?.copyWith(color: AppPalette.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestedMealsDeck extends StatelessWidget {
  const _SuggestedMealsDeck({required this.items});

  final List<KundalikItem> items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 208,
      child: ListView.separated(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.only(bottom: 4),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) => SizedBox(
          height: 158,
          child: _SuggestedMealCard(item: items[index]),
        ),
      ),
    );
  }
}

class _SuggestedMealCard extends StatelessWidget {
  const _SuggestedMealCard({required this.item});

  final KundalikItem item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stats = <String>[
      if (item.portionG != null && item.portionG! > 0)
        formatGrams(item.portionG!),
      if (item.kcal != null && item.kcal! > 0) formatKcal(item.kcal!),
    ];
    return Card(
      color: AppPalette.surface,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MealThumbnail(
              label: item.foodNameUz,
              imageUrl: item.imageUrl,
              width: 112,
              height: 138,
              radius: 14,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.foodNameUz,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  if (stats.isNotEmpty)
                    Text(
                      stats.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(
                        color: AppPalette.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (item.proteinG != null ||
                      item.fatG != null ||
                      item.carbsG != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'O ${formatGrams(item.proteinG ?? 0)} · '
                      'Y ${formatGrams(item.fatG ?? 0)} · '
                      'U ${formatGrams(item.carbsG ?? 0)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(fontSize: 10),
                    ),
                  ],
                  const SizedBox(height: 5),
                  Expanded(
                    child: Text(
                      item.reasonUz,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(
                        color: AppPalette.onSurfaceMuted,
                        height: 1.25,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      if (item.cookingMethod != null &&
                          item.cookingMethod!.isNotEmpty)
                        Flexible(
                          child: Text(
                            item.cookingMethod!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: AppPalette.secondary,
                            ),
                          ),
                        ),
                      const Spacer(),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: AppPalette.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: AppPalette.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealSlotCard extends StatelessWidget {
  const _MealSlotCard({required this.slot});

  final KundalikSlot slot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final total =
        slot.canEat.length + slot.limit.length + slot.avoid.length;
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0x88C9D8CF)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -3),
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        title: Row(
          children: [
            Expanded(
              child: Text(
                slot.titleUz,
                style: text.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (slot.timeWindow.isNotEmpty)
              Text(
                slot.timeWindow,
                style: text.labelSmall?.copyWith(fontSize: 10),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (total > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppPalette.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$total',
                  style: text.labelSmall?.copyWith(
                    color: AppPalette.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(width: 2),
            const Icon(Icons.expand_more_rounded, size: 20),
          ],
        ),
        children: [
          if (slot.emptyNoticeUz != null && total == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                l10n.kundalikEmptySlot,
                style: text.bodySmall?.copyWith(color: AppPalette.onSurfaceMuted),
              ),
            ),
          if (slot.canEat.isNotEmpty) ...[
            _SectionLabel(
              title: l10n.kundalikCanEat,
              color: AppPalette.secondary,
            ),
            ...slot.canEat.map((item) => _FoodRow(item: item)),
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.color});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  const _FoodRow({required this.item});

  final KundalikItem item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final parts = <String>[];
    if (item.portionG != null && item.portionG! > 0) {
      parts.add('${item.portionUnit == 'g' ? formatGrams(item.portionG!) : '${formatInt(item.portionG!)} ${item.portionUnit}'}');
    }
    if (item.kcal != null && item.kcal! > 0) {
      parts.add(formatKcal(item.kcal!));
    }
    if (item.cookingMethod != null && item.cookingMethod!.isNotEmpty) {
      parts.add(item.cookingMethod!);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(item.foodNameUz, style: text.bodyMedium),
              ),
              if (item.severity == 'hard')
                const Icon(
                  Icons.block_rounded,
                  size: 16,
                  color: AppPalette.error,
                ),
            ],
          ),
          if (parts.isNotEmpty)
            Text(parts.join(' · '), style: text.labelSmall),
          if (item.reasonUz.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              '${item.reasonTag}: ${item.reasonUz}',
              style: text.labelSmall?.copyWith(color: AppPalette.onSurfaceMuted),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
