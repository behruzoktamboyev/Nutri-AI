import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/scaling/app_scale_tokens.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../shared/widgets/odometer_number.dart';
import '../../diary/models/diary_models.dart';
import '../../dishes/domain/cooking_manuals.dart';
import '../../marketplace/models/marketplace_models.dart';
import '../models/kundalik_models.dart';

class KundalikGuidancePanel extends StatelessWidget {
  const KundalikGuidancePanel({
    super.key,
    required this.data,
    required this.diary,
    this.activeOrders = const [],
    this.replayKey = 0,
    this.onLogSuggested,
    this.onEditEntry,
    this.onDeleteEntry,
    this.onAddToSlot,
  });

  final KundalikData data;
  final DailyDiary diary;
  final List<FoodOrder> activeOrders;
  final int replayKey;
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

  KundalikSlot _slotForKey(BuildContext context, String key) {
    final l10n = context.l10n;
    final matchKey = key == 'snack' ? 'snack_1' : key;
    final exact = data.mealSlots.where((s) => s.key == key);
    if (exact.isNotEmpty) return exact.first;
    final alt = data.mealSlots.where((s) => s.key == matchKey);
    if (alt.isNotEmpty) return alt.first;
    return KundalikSlot(
      key: key,
      titleUz: mealSlotLabel(l10n, _toMealSlot(key)),
      canEat: const [],
      limit: const [],
      avoid: const [],
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    final slotKeys = <String>[..._mainSlotOrder];
    if (diary.entriesFor(MealSlot.snack).isNotEmpty ||
        _orderForSlot(activeOrders, MealSlot.snack) != null) {
      slotKeys.add('snack');
    }

    final mainSlots = [
      for (final key in slotKeys) _slotForKey(context, key),
    ];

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
                        context.l10n.kundalikReviewNeeded,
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
              replayKey: replayKey,
              onLogSuggested: onLogSuggested == null
                  ? null
                  : (item) => onLogSuggested!(mealSlot, item),
              onEditEntry: onEditEntry,
              onDeleteEntry: onDeleteEntry,
              onAddToSlot:
                  onAddToSlot == null ? null : () => onAddToSlot!(mealSlot),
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

class _SlotCardData {
  const _SlotCardData({
    required this.item,
    required this.locked,
    required this.lockedByOrder,
    this.entry,
    this.order,
  });

  final KundalikItem item;
  final bool locked;
  final bool lockedByOrder;
  final FoodLogEntry? entry;
  final FoodOrder? order;
}

class _SlotSuggestionCarousel extends StatefulWidget {
  const _SlotSuggestionCarousel({
    required this.slot,
    required this.mealSlot,
    required this.loggedEntries,
    required this.activeOrder,
    this.replayKey = 0,
    this.onLogSuggested,
    this.onEditEntry,
    this.onDeleteEntry,
    this.onAddToSlot,
  });

  final KundalikSlot slot;
  final MealSlot mealSlot;
  final List<FoodLogEntry> loggedEntries;
  final FoodOrder? activeOrder;
  final int replayKey;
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

  bool get _hasLogged =>
      widget.loggedEntries.isNotEmpty || widget.activeOrder != null;

  String _normalize(String text) => text
      .toLowerCase()
      .replaceAll("'", '')
      .replaceAll('‘', '')
      .replaceAll('’', '')
      .replaceAll('`', '')
      .trim();

  List<_SlotCardData> _buildCards() {
    final cards = <_SlotCardData>[];
    final loggedDishIds = <int>{};
    final loggedNormNames = <String>{};

    KundalikItem? matchSuggestion(FoodLogEntry entry) {
      for (final item in widget.slot.canEat) {
        if (entry.dishId != null && item.dishId == entry.dishId) return item;
        if (_normalize(item.foodNameUz) == _normalize(entry.nameUz)) {
          return item;
        }
      }
      return null;
    }

    // Show newest logged meals first so newly added items appear right away,
    // sitting side-by-side with earlier logged meals and suggested dishes.
    for (final entry in widget.loggedEntries.reversed) {
      if (entry.dishId != null) loggedDishIds.add(entry.dishId!);
      loggedNormNames.add(_normalize(entry.nameUz));
      final matched = matchSuggestion(entry);
      cards.add(
        _SlotCardData(
          item: KundalikItem(
            sourceRuleId: matched?.sourceRuleId,
            foodNameUz: entry.nameUz,
            dishId: entry.dishId ?? matched?.dishId,
            imageUrl: matched?.imageUrl,
            portionG: entry.weightG,
            kcal: entry.kcal,
            proteinG: entry.proteinG,
            fatG: entry.fatG,
            carbsG: entry.carbsG,
            cookingMethod: matched?.cookingMethod,
            reasonTag: matched?.reasonTag ?? 'logged',
            reasonUz: matched?.reasonUz ?? '',
            severity: matched?.severity ?? 'limit',
            verified: matched?.verified ?? false,
          ),
          locked: true,
          lockedByOrder: entry.source == FoodSource.order,
          entry: entry,
        ),
      );
    }

    final order = widget.activeOrder;
    if (order != null && widget.loggedEntries.isEmpty) {
      final orderTitle = order.items.isNotEmpty
          ? order.items.map((i) => i.nameUz).join(', ')
          : order.kitchenName;
      final totalKcal =
          order.items.fold<double>(0, (s, i) => s + (i.kcal * i.quantity));
      final totalG =
          order.items.fold<double>(0, (s, i) => s + (i.weightG * i.quantity));
      final totalP =
          order.items.fold<double>(0, (s, i) => s + (i.proteinG * i.quantity));
      final totalF =
          order.items.fold<double>(0, (s, i) => s + (i.fatG * i.quantity));
      final totalC =
          order.items.fold<double>(0, (s, i) => s + (i.carbsG * i.quantity));
      loggedNormNames.add(_normalize(orderTitle));
      cards.add(
        _SlotCardData(
          item: KundalikItem(
            foodNameUz: orderTitle,
            portionG: totalG > 0 ? totalG : null,
            kcal: totalKcal > 0 ? totalKcal : null,
            proteinG: totalP > 0 ? totalP : null,
            fatG: totalF > 0 ? totalF : null,
            carbsG: totalC > 0 ? totalC : null,
            reasonTag: 'order',
            reasonUz: '${order.kitchenName} · ${formatUzs(order.totalUzs)}',
            severity: 'limit',
            verified: false,
          ),
          locked: true,
          lockedByOrder: true,
          order: order,
        ),
      );
    }

    for (final item in widget.slot.canEat) {
      final alreadyLogged =
          (item.dishId != null && loggedDishIds.contains(item.dishId)) ||
              loggedNormNames.contains(_normalize(item.foodNameUz));
      if (alreadyLogged) continue;
      cards.add(
        _SlotCardData(
          item: item,
          locked: false,
          lockedByOrder: false,
        ),
      );
    }

    return cards;
  }

  @override
  void initState() {
    super.initState();
    _controller = PageController(
      initialPage: 0,
      viewportFraction: _viewportFraction,
    );
    _controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant _SlotSuggestionCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.loggedEntries.length != oldWidget.loggedEntries.length &&
        widget.loggedEntries.isNotEmpty &&
        _controller.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) {
          _controller.animateToPage(
            0,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      });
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
    final cards = _buildCards();
    final slotTitle = mealSlotLabel(l10n, widget.mealSlot);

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
                  color: _hasLogged
                      ? context.nutri.accentContainer
                      : context.colors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _hasLogged ? Icons.check_circle_rounded : _slotIcon(),
                  size: 16,
                  color: _hasLogged
                      ? context.colors.secondary
                      : context.colors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(slotTitle, style: text.titleSmall),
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
              if (widget.loggedEntries.isNotEmpty) ...[
                AppPill(
                  label:
                      '${widget.loggedEntries.length} ${l10n.homeEaten.toLowerCase()}',
                  background: context.nutri.accentContainer,
                  foreground: context.colors.secondary,
                  icon: Icons.check_circle_rounded,
                ),
                const SizedBox(width: 4),
              ] else if (widget.activeOrder != null) ...[
                AppPill(
                  label: l10n.orderBadge,
                  background: context.nutri.accentContainer,
                  foreground: context.colors.secondary,
                  icon: Icons.delivery_dining_rounded,
                ),
                const SizedBox(width: 4),
              ] else if (cards.length > 1) ...[
                Icon(
                  Icons.swipe_rounded,
                  size: 15,
                  color: context.nutri.muted,
                ),
                const SizedBox(width: 4),
                OdometerNumber(
                  value: '${cards.length}',
                  replayKey: widget.replayKey,
                  duration: const Duration(milliseconds: 780),
                  minSpins: 3,
                  maxSpins: 3,
                  style: text.labelSmall?.copyWith(
                    color: context.nutri.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              if (widget.onAddToSlot != null)
                IconButton(
                  tooltip: l10n.addMeal,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  onPressed: widget.onAddToSlot,
                  icon: Icon(
                    Icons.add_circle_outline_rounded,
                    size: 20,
                    color: context.colors.primary,
                  ),
                ),
            ],
          ),
        ),
        if (cards.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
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
            height: context.sc.s(154, min: 150, max: 220),
            child: PageView.builder(
              controller: _controller,
              physics: const BouncingScrollPhysics(),
              padEnds: true,
              itemCount: cards.length,
              itemBuilder: (context, index) {
                final card = cards[index];
                final dist = (_page - index).abs().clamp(0.0, 1.0);
                final opacity = 1.0 - (dist * 0.22);
                return Opacity(
                  opacity: opacity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: _SuggestedMealCard(
                      item: card.item,
                      focused: dist < 0.25,
                      locked: card.locked,
                      lockedEntry: card.entry,
                      lockedByOrder: card.lockedByOrder && card.entry == null,
                      replayKey: widget.replayKey,
                      onTap: () => _showKundalikFoodDetails(
                        context,
                        item: card.item,
                        locked: card.locked,
                        lockedByOrder: card.lockedByOrder && card.entry == null,
                        entry: card.entry,
                        onLog: card.locked || widget.onLogSuggested == null
                            ? null
                            : () => widget.onLogSuggested!(card.item),
                        onEdit: card.entry != null ? widget.onEditEntry : null,
                        onDelete:
                            card.entry != null ? widget.onDeleteEntry : null,
                      ),
                      onLog: card.locked || widget.onLogSuggested == null
                          ? null
                          : () => widget.onLogSuggested!(card.item),
                      onEdit: card.entry != null ? widget.onEditEntry : null,
                      onDelete:
                          card.entry != null ? widget.onDeleteEntry : null,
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
    this.replayKey = 0,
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
  final int replayKey;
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
        context.nutrition.grams(item.portionG!),
      if (item.kcal != null && item.kcal! > 0)
        context.nutrition.kcal(item.kcal!),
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
                label: context.foodName(
                  item.foodNameUz,
                  nameRu: item.nameRu,
                  nameEn: item.nameEn,
                ),
                imageUrl: item.imageUrl,
                width: context.sc.s(88, min: 80, max: 100),
                height: context.sc.s(88, min: 80, max: 100),
                radius: context.sc.radius(12),
              ),
              SizedBox(width: context.sc.gap(12)),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            context.foodName(
                              item.foodNameUz,
                              nameRu: item.nameRu,
                              nameEn: item.nameEn,
                            ),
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
                      OdometerNumber(
                        value: stats.join(' · '),
                        replayKey: replayKey,
                        duration: const Duration(milliseconds: 800),
                        minSpins: 3,
                        maxSpins: 3,
                        style: text.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    SizedBox(height: context.sc.gap(4)),
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: item.proteinG != null && item.proteinG! > 0
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.primaryContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: OdometerNumber(
                                        value:
                                            '${l10n.protein} ${context.nutrition.grams(item.proteinG!)}',
                                        replayKey: replayKey,
                                        duration:
                                            const Duration(milliseconds: 780),
                                        minSpins: 3,
                                        maxSpins: 3,
                                        style: text.labelSmall?.copyWith(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: colors.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  )
                                : item.cookingMethod != null &&
                                        item.cookingMethod!.isNotEmpty
                                    ? Text(
                                        item.cookingMethod!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.labelSmall?.copyWith(
                                          color: colors.secondary,
                                          fontSize: 11,
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(width: 4),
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
                                width: context.sc.tap(30),
                                height: context.sc.tap(30),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: context.sc.s(18),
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
  final steps = CookingManuals.resolve(
    name: item.foodNameUz,
    cookingMethod: item.cookingMethod,
  );
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MealThumbnail(
                    label: sheetContext.foodName(
                      item.foodNameUz,
                      nameRu: item.nameRu,
                      nameEn: item.nameEn,
                    ),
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
                        Text(
                          sheetContext.foodName(
                            item.foodNameUz,
                            nameRu: item.nameRu,
                            nameEn: item.nameEn,
                          ),
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (item.portionG != null && item.portionG! > 0)
                              AppPill(
                                label:
                                    '${sheetContext.nutrition.grams(item.portionG!)} · ${sheetContext.nutrition.kcal(item.kcal ?? 0)}',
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
                        value: sheetContext.nutrition.grams(item.proteinG ?? 0),
                        background: colors.primaryContainer,
                        foreground: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DetailMacroTile(
                        label: l10n.fat,
                        value: sheetContext.nutrition.grams(item.fatG ?? 0),
                        background: sheetContext.nutri.warningContainer,
                        foreground: sheetContext.nutri.fat,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _DetailMacroTile(
                        label: l10n.carbs,
                        value: sheetContext.nutrition.grams(item.carbsG ?? 0),
                        background: sheetContext.nutri.accentContainer,
                        foreground: colors.secondary,
                      ),
                    ),
                  ],
                ),
              ],
              if (steps.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(l10n.stepsTitle, style: text.titleSmall),
                const SizedBox(height: 8),
                ...List.generate(steps.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: colors.primaryContainer,
                          child: Text(
                            '${i + 1}',
                            style: text.labelSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            steps[i],
                            style: text.bodySmall?.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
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
