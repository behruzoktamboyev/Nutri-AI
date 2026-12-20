import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diary/models/diary_models.dart';
import '../../marketplace/models/marketplace_models.dart';
import '../models/kundalik_models.dart';

class KundalikGuidancePanel extends StatelessWidget {
  const KundalikGuidancePanel({
    super.key,
    required this.data,
    required this.diary,
    this.activeOrders = const [],
    this.onLogSuggested,
    this.onEditEntry,
    this.onDeleteEntry,
    this.onAddToSlot,
  });

  final KundalikData data;
  final DailyDiary diary;
  final List<FoodOrder> activeOrders;
  final void Function(MealSlot slot, KundalikItem item)? onLogSuggested;
  final ValueChanged<FoodLogEntry>? onEditEntry;
  final ValueChanged<FoodLogEntry>? onDeleteEntry;
  final ValueChanged<MealSlot>? onAddToSlot;

  static const _mainSlotOrder = ['breakfast', 'lunch', 'supper'];

  static MealSlot _toMealSlot(String key) {
    return switch (key) {
      'breakfast' => MealSlot.breakfast,
      'lunch' => MealSlot.lunch,
      'supper' || 'dinner' => MealSlot.dinner,
      _ => MealSlot.snack,
    };
  }

  static FoodOrder? _orderForSlot(List<FoodOrder> orders, MealSlot slot) {
    for (final order in orders) {
      if (order.status == OrderStatus.cancelled ||
          order.status == OrderStatus.rejected) {
        continue;
      }
      if (order.mealSlot == slot.wire) return order;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;

    // Keep strictly the 3 main slots (Nonushta, Tushlik, Kechki ovqat).
    final mainSlots = <KundalikSlot>[];
    for (final key in _mainSlotOrder) {
      final found = data.mealSlots.where((s) => s.key == key);
      if (found.isNotEmpty) {
        mainSlots.add(found.first);
      } else {
        mainSlots.add(
          KundalikSlot(
            key: key,
            titleUz: mealSlotLabel(l10n, _toMealSlot(key)),
            canEat: const [],
            limit: const [],
            avoid: const [],
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.needsDietitianReview) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.nutri.warningContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: context.nutri.warning.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.health_and_safety_outlined,
                      size: 18,
                      color: context.nutri.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.kundalikReviewNeeded,
                        style: text.titleSmall?.copyWith(
                          color: context.nutri.warning,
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
                        color: context.colors.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        ...mainSlots.map((slot) {
          final mealSlot = _toMealSlot(slot.key);
          final logged = diary.entriesFor(mealSlot);
          final activeOrder = _orderForSlot(activeOrders, mealSlot);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SlotSuggestionCarousel(
              slot: slot,
              mealSlot: mealSlot,
              loggedEntries: logged,
              activeOrder: activeOrder,
              onLogSuggested: onLogSuggested == null
                  ? null
                  : (item) => onLogSuggested!(mealSlot, item),
              onEditEntry: onEditEntry,
              onDeleteEntry: onDeleteEntry,
              onAddToSlot: onAddToSlot == null
                  ? null
                  : () => onAddToSlot!(mealSlot),
            ),
          );
        }),
        if (data.noticeUz.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 8),
            child: Text(
              data.noticeUz,
              style: text.labelSmall?.copyWith(
                color: context.nutri.muted,
              ),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

class _SlotSuggestionCarousel extends StatefulWidget {
  const _SlotSuggestionCarousel({
    required this.slot,
    required this.mealSlot,
    required this.loggedEntries,
    required this.activeOrder,
    this.onLogSuggested,
    this.onEditEntry,
    this.onDeleteEntry,
    this.onAddToSlot,
  });

  final KundalikSlot slot;
  final MealSlot mealSlot;
  final List<FoodLogEntry> loggedEntries;
  final FoodOrder? activeOrder;
  final ValueChanged<KundalikItem>? onLogSuggested;
  final ValueChanged<FoodLogEntry>? onEditEntry;
  final ValueChanged<FoodLogEntry>? onDeleteEntry;
  final VoidCallback? onAddToSlot;

  @override
  State<_SlotSuggestionCarousel> createState() =>
      _SlotSuggestionCarouselState();
}

class _SlotSuggestionCarouselState extends State<_SlotSuggestionCarousel> {
  static const double _viewportFraction = 0.93;
  late PageController _controller;
  double _page = 0;

  bool get _isLocked =>
      widget.loggedEntries.isNotEmpty || widget.activeOrder != null;

  FoodLogEntry? get _primaryEntry =>
      widget.loggedEntries.isEmpty ? null : widget.loggedEntries.last;

  String _normalize(String text) => text
      .toLowerCase()
      .replaceAll("'", '')
      .replaceAll('‘', '')
      .replaceAll('’', '')
      .replaceAll('`', '')
      .trim();

  int _matchedIndex(List<KundalikItem> items) {
    final entry = _primaryEntry;
    if (entry != null) {
      for (var i = 0; i < items.length; i++) {
        if (entry.dishId != null && items[i].dishId == entry.dishId) {
          return i;
        }
      }
      final normEntry = _normalize(entry.nameUz);
      for (var i = 0; i < items.length; i++) {
        if (_normalize(items[i].foodNameUz) == normEntry) {
          return i;
        }
      }
    }
    final order = widget.activeOrder;
    if (order != null && order.items.isNotEmpty) {
      final normOrder = _normalize(order.items.first.nameUz);
      for (var i = 0; i < items.length; i++) {
        if (_normalize(items[i].foodNameUz) == normOrder) {
          return i;
        }
      }
    }
    return -1;
  }

  @override
  void initState() {
    super.initState();
    final matched = _isLocked ? _matchedIndex(widget.slot.canEat) : -1;
    final initial = matched >= 0 ? matched : 0;
    _page = initial.toDouble();
    _controller = PageController(
      initialPage: initial,
      viewportFraction: _viewportFraction,
    );
    _controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant _SlotSuggestionCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isLocked) {
      final matched = _matchedIndex(widget.slot.canEat);
      if (matched >= 0 &&
          _controller.hasClients &&
          _controller.page?.round() != matched) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _controller.hasClients) {
            _controller.animateToPage(
              matched,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
            );
          }
        });
      }
    }
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final p = _controller.page ?? 0;
    if ((p - _page).abs() > 0.005) {
      setState(() => _page = p);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  IconData _slotIcon() {
    return switch (widget.mealSlot) {
      MealSlot.breakfast => Icons.wb_sunny_outlined,
      MealSlot.lunch => Icons.lunch_dining_outlined,
      MealSlot.dinner => Icons.nights_stay_outlined,
      MealSlot.snack => Icons.cookie_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final items = widget.slot.canEat;
    final matched = _isLocked ? _matchedIndex(items) : -1;
    final showCustomLocked = _isLocked && matched < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _isLocked
                      ? context.nutri.accentContainer
                      : context.colors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _isLocked ? Icons.lock_rounded : _slotIcon(),
                  size: 16,
                  color: _isLocked
                      ? context.colors.secondary
                      : context.colors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.slot.titleUz, style: text.titleSmall),
                    if (widget.slot.timeWindow.isNotEmpty)
                      Text(
                        widget.slot.timeWindow,
                        style: text.labelSmall?.copyWith(
                          color: context.nutri.muted,
                          fontSize: 10.5,
                        ),
                      ),
                  ],
                ),
              ),
              if (_isLocked)
                AppPill(
                  label: _primaryEntry != null ? 'Yeyildi' : 'Buyurtma',
                  background: context.nutri.accentContainer,
                  foreground: context.colors.secondary,
                  icon: _primaryEntry != null
                      ? Icons.check_circle_rounded
                      : Icons.delivery_dining_rounded,
                )
              else if (items.length > 1)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.swipe_rounded,
                      size: 15,
                      color: context.nutri.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${items.length}',
                      style: text.labelSmall?.copyWith(
                        color: context.nutri.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (showCustomLocked)
          _LockedCustomCard(
            entry: _primaryEntry,
            extraCount: widget.loggedEntries.length > 1
                ? widget.loggedEntries.length - 1
                : 0,
            totalKcal: widget.loggedEntries
                .fold<double>(0, (sum, e) => sum + e.kcal),
            order: widget.activeOrder,
            onEdit: widget.onEditEntry,
            onDelete: widget.onDeleteEntry,
          )
        else if (items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.kundalikEmptySlot,
                      style: text.bodySmall?.copyWith(
                        color: context.nutri.muted,
                      ),
                    ),
                  ),
                  if (widget.onAddToSlot != null)
                    TextButton.icon(
                      onPressed: widget.onAddToSlot,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.quickAdd),
                    ),
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 118,
            child: PageView.builder(
              controller: _controller,
              physics: _isLocked
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              padEnds: true,
              itemCount: items.length,
              itemBuilder: (context, index) {
                final dist = (_page - index).abs().clamp(0.0, 1.0);
                final scale = 1.0 - (dist * 0.10);
                final opacity = _isLocked
                    ? (index == matched ? 1.0 : 0.42)
                    : (1.0 - (dist * 0.24));
                final isThisLocked = _isLocked && index == matched;
                return Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: _SuggestedMealCard(
                        item: items[index],
                        focused: dist < 0.25,
                        locked: isThisLocked,
                        lockedEntry: isThisLocked ? _primaryEntry : null,
                        lockedByOrder:
                            isThisLocked && _primaryEntry == null,
                        onTap: () => _showKundalikFoodDetails(
                          context,
                          item: items[index],
                          locked: isThisLocked,
                          lockedByOrder:
                              isThisLocked && _primaryEntry == null,
                          entry: isThisLocked ? _primaryEntry : null,
                          onLog: _isLocked || widget.onLogSuggested == null
                              ? null
                              : () => widget.onLogSuggested!(items[index]),
                          onEdit: isThisLocked && _primaryEntry != null
                              ? widget.onEditEntry
                              : null,
                          onDelete: isThisLocked && _primaryEntry != null
                              ? widget.onDeleteEntry
                              : null,
                        ),
                        onLog: _isLocked || widget.onLogSuggested == null
                            ? null
                            : () => widget.onLogSuggested!(items[index]),
                        onEdit: isThisLocked && _primaryEntry != null
                            ? widget.onEditEntry
                            : null,
                        onDelete: isThisLocked && _primaryEntry != null
                            ? widget.onDeleteEntry
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SuggestedMealCard extends StatelessWidget {
  const _SuggestedMealCard({
    required this.item,
    required this.focused,
    required this.locked,
    this.lockedEntry,
    this.lockedByOrder = false,
    this.onTap,
    this.onLog,
    this.onEdit,
    this.onDelete,
  });

  final KundalikItem item;
  final bool focused;
  final bool locked;
  final FoodLogEntry? lockedEntry;
  final bool lockedByOrder;
  final VoidCallback? onTap;
  final VoidCallback? onLog;
  final ValueChanged<FoodLogEntry>? onEdit;
  final ValueChanged<FoodLogEntry>? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final stats = <String>[
      if (item.portionG != null && item.portionG! > 0)
        formatGrams(item.portionG!),
      if (item.kcal != null && item.kcal! > 0) formatKcal(item.kcal!),
    ];
    final colors = context.colors;
    return Material(
      color: locked
          ? context.nutri.accentContainer.withValues(alpha: 0.45)
          : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: locked
              ? context.nutri.accent
              : focused
                  ? colors.primary.withValues(alpha: 0.35)
                  : colors.outline.withValues(alpha: 0.55),
          width: locked ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              MealThumbnail(
                label: item.foodNameUz,
                imageUrl: item.imageUrl,
                width: 88,
                height: 88,
                radius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.foodNameUz,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(height: 1.2),
                          ),
                        ),
                        if (locked && lockedEntry != null)
                          _EntryPopupMenu(
                            entry: lockedEntry!,
                            onEdit: onEdit,
                            onDelete: onDelete,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (stats.isNotEmpty)
                      Text(
                        stats.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const Spacer(),
                    Row(
                      children: [
                        if (item.proteinG != null && item.proteinG! > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${l10n.protein} ${formatGrams(item.proteinG!)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall?.copyWith(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          )
                        else if (item.cookingMethod != null &&
                            item.cookingMethod!.isNotEmpty)
                          Flexible(
                            child: Text(
                              item.cookingMethod!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall?.copyWith(
                                color: colors.secondary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        const Spacer(),
                        if (locked)
                          AppPill(
                            label: lockedByOrder
                                ? l10n.orderBadge
                                : l10n.homeEaten,
                            background: context.nutri.accentContainer,
                            foreground: colors.secondary,
                            icon: lockedByOrder
                                ? Icons.delivery_dining_rounded
                                : Icons.check_rounded,
                          )
                        else if (onLog != null)
                          Material(
                            color: colors.primary,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: onLog,
                              child: SizedBox(
                                width: 30,
                                height: 30,
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 18,
                                  color: colors.onPrimary,
                                ),
                              ),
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
      ),
    );
  }
}

class _LockedCustomCard extends StatelessWidget {
  const _LockedCustomCard({
    required this.entry,
    required this.extraCount,
    required this.totalKcal,
    required this.order,
    this.onEdit,
    this.onDelete,
  });

  final FoodLogEntry? entry;
  final int extraCount;
  final double totalKcal;
  final FoodOrder? order;
  final ValueChanged<FoodLogEntry>? onEdit;
  final ValueChanged<FoodLogEntry>? onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isEntry = entry != null;
    final title = isEntry
        ? entry!.nameUz
        : (order?.items.isNotEmpty ?? false)
            ? order!.items.map((i) => i.nameUz).join(', ')
            : order?.kitchenName ?? 'Buyurtma';
    final subtitle = isEntry
        ? '${formatGrams(entry!.weightG)} · ${formatKcal(totalKcal)}'
            '${extraCount > 0 ? ' (+$extraCount taom)' : ''}'
        : '${order?.kitchenName ?? ''} · ${formatUzs(order?.totalUzs ?? 0)}';

    return Material(
      color: context.nutri.accentContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: context.nutri.accent, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showLockedCustomDetails(
          context,
          title: title,
          subtitle: subtitle,
          entry: entry,
          order: order,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: context.nutri.accentContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isEntry
                      ? Icons.check_circle_rounded
                      : Icons.delivery_dining_rounded,
                  color: context.colors.secondary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: context.nutri.muted,
                      ),
                    ),
                    if (isEntry) ...[
                      const SizedBox(height: 3),
                      Text(
                        '${context.l10n.protein}: ${formatGrams(entry!.proteinG)} · '
                        '${context.l10n.carbs}: ${formatGrams(entry!.carbsG)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall?.copyWith(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isEntry)
                _EntryPopupMenu(
                  entry: entry!,
                  onEdit: onEdit,
                  onDelete: onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showKundalikFoodDetails(
  BuildContext context, {
  required KundalikItem item,
  required bool locked,
  required bool lockedByOrder,
  FoodLogEntry? entry,
  VoidCallback? onLog,
  ValueChanged<FoodLogEntry>? onEdit,
  ValueChanged<FoodLogEntry>? onDelete,
}) {
  final l10n = context.l10n;
  final text = Theme.of(context).textTheme;
  final colors = context.colors;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MealThumbnail(
                    label: item.foodNameUz,
                    imageUrl: item.imageUrl,
                    width: 88,
                    height: 88,
                    radius: 14,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.foodNameUz, style: text.titleMedium),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (item.portionG != null && item.portionG! > 0)
                              AppPill(
                                label:
                                    '${formatGrams(item.portionG!)} · ${formatKcal(item.kcal ?? 0)}',
                                background: colors.primaryContainer,
                                foreground: colors.primary,
                              ),
                            if (locked)
                              AppPill(
                                label: lockedByOrder
                                    ? l10n.orderBadge
                                    : l10n.homeEaten,
                                background: sheetContext.nutri.accentContainer,
                                foreground: colors.secondary,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (item.reasonUz.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  item.reasonUz,
                  style: text.bodyMedium?.copyWith(height: 1.45),
                ),
              ],
              if (item.cookingMethod != null &&
                  item.cookingMethod!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.soup_kitchen_outlined,
                      size: 16,
                      color: colors.secondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item.cookingMethod!,
                      style: text.labelLarge?.copyWith(color: colors.secondary),
                    ),
                  ],
                ),
              ],
              if (item.proteinG != null ||
                  item.fatG != null ||
                  item.carbsG != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DetailMacroTile(
                        label: l10n.protein,
                        value: formatGrams(item.proteinG ?? 0),
                        background: colors.primaryContainer,
                        foreground: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DetailMacroTile(
                        label: l10n.fat,
                        value: formatGrams(item.fatG ?? 0),
                        background: sheetContext.nutri.warningContainer,
                        foreground: sheetContext.nutri.fat,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DetailMacroTile(
                        label: l10n.carbs,
                        value: formatGrams(item.carbsG ?? 0),
                        background: sheetContext.nutri.accentContainer,
                        foreground: colors.secondary,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              if (!locked && onLog != null)
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    onLog();
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.addToDiary),
                )
              else if (locked && entry != null)
                Row(
                  children: [
                    if (onEdit != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            onEdit(entry);
                          },
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(l10n.edit),
                        ),
                      ),
                    if (onEdit != null && onDelete != null)
                      const SizedBox(width: 10),
                    if (onDelete != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            onDelete(entry);
                          },
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: colors.error,
                          ),
                          label: Text(
                            l10n.delete,
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      );
    },
  );
}

void _showLockedCustomDetails(
  BuildContext context, {
  required String title,
  required String subtitle,
  FoodLogEntry? entry,
  FoodOrder? order,
  ValueChanged<FoodLogEntry>? onEdit,
  ValueChanged<FoodLogEntry>? onDelete,
}) {
  final l10n = context.l10n;
  final text = Theme.of(context).textTheme;
  final colors = context.colors;
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: text.titleMedium),
            const SizedBox(height: 6),
            Text(subtitle, style: text.bodyMedium?.copyWith(color: sheetContext.nutri.muted)),
            if (entry != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _DetailMacroTile(
                      label: l10n.protein,
                      value: formatGrams(entry.proteinG),
                      background: colors.primaryContainer,
                      foreground: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DetailMacroTile(
                      label: l10n.fat,
                      value: formatGrams(entry.fatG),
                      background: sheetContext.nutri.warningContainer,
                      foreground: sheetContext.nutri.fat,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DetailMacroTile(
                      label: l10n.carbs,
                      value: formatGrams(entry.carbsG),
                      background: sheetContext.nutri.accentContainer,
                      foreground: colors.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (onEdit != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onEdit(entry);
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.edit),
                      ),
                    ),
                  if (onEdit != null && onDelete != null)
                    const SizedBox(width: 10),
                  if (onDelete != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onDelete(entry);
                        },
                        icon: Icon(Icons.delete_outline_rounded, color: colors.error),
                        label: Text(l10n.delete, style: TextStyle(color: colors.error)),
                      ),
                    ),
                ],
              ),
            ] else if (order != null) ...[
              const SizedBox(height: 12),
              Text(
                order.items.map((i) => '${i.nameUz} ×${i.quantity}').join(', '),
                style: text.bodyMedium,
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _DetailMacroTile extends StatelessWidget {
  const _DetailMacroTile({
    required this.label,
    required this.value,
    required this.background,
    required this.foreground,
  });

  final String label;
  final String value;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: text.titleSmall?.copyWith(
              color: context.colors.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryPopupMenu extends StatelessWidget {
  const _EntryPopupMenu({
    required this.entry,
    this.onEdit,
    this.onDelete,
  });

  final FoodLogEntry entry;
  final ValueChanged<FoodLogEntry>? onEdit;
  final ValueChanged<FoodLogEntry>? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<String>(
      tooltip: l10n.edit,
      padding: EdgeInsets.zero,
      iconSize: 19,
      onSelected: (value) {
        if (value == 'edit') {
          onEdit?.call(entry);
        } else if (value == 'delete') {
          onDelete?.call(entry);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              const Icon(Icons.edit_outlined, size: 18),
              const SizedBox(width: 8),
              Text(l10n.edit),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              const Icon(Icons.delete_outline_rounded, size: 18),
              const SizedBox(width: 8),
              Text(l10n.delete),
            ],
          ),
        ),
      ],
    );
  }
}
