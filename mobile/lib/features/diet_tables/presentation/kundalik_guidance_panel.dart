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
              color: AppPalette.warningContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppPalette.warning.withValues(alpha: 0.4),
              ),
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
          const SizedBox(height: 12),
        ],
        ...mainSlots.map((slot) {
          final mealSlot = _toMealSlot(slot.key);
          final logged = diary.entriesFor(mealSlot);
          final activeOrder = _orderForSlot(activeOrders, mealSlot);
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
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
                color: AppPalette.onSurfaceMuted,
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
  static const double _viewportFraction = 0.80;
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
                      ? AppPalette.accentContainer
                      : AppPalette.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _isLocked ? Icons.lock_rounded : _slotIcon(),
                  size: 16,
                  color: _isLocked ? AppPalette.secondary : AppPalette.primary,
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
                          color: AppPalette.onSurfaceMuted,
                          fontSize: 10.5,
                        ),
                      ),
                  ],
                ),
              ),
              if (_isLocked)
                AppPill(
                  label: _primaryEntry != null ? 'Yeyildi' : 'Buyurtma',
                  background: AppPalette.accentContainer,
                  foreground: AppPalette.secondary,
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
                      color: AppPalette.onSurfaceMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${items.length}',
                      style: text.labelSmall?.copyWith(
                        color: AppPalette.onSurfaceMuted,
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
                        color: AppPalette.onSurfaceMuted,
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
            height: 170,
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
    this.onLog,
    this.onEdit,
    this.onDelete,
  });

  final KundalikItem item;
  final bool focused;
  final bool locked;
  final FoodLogEntry? lockedEntry;
  final bool lockedByOrder;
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
    return Container(
      decoration: BoxDecoration(
        color: locked ? const Color(0xFFF3FAF6) : AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: locked
              ? AppPalette.accent
              : focused
                  ? AppPalette.primary.withValues(alpha: 0.28)
                  : const Color(0x88C9D8CF),
          width: locked ? 1.5 : 1,
        ),
        boxShadow: focused || locked
            ? const [
                BoxShadow(
                  color: Color(0x140F3D2E),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MealThumbnail(
              label: item.foodNameUz,
              imageUrl: item.imageUrl,
              width: 98,
              height: 138,
              radius: 13,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.foodNameUz,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall,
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
                  const SizedBox(height: 3),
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
                  const SizedBox(height: 4),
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
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      const Spacer(),
                      if (locked)
                        AppPill(
                          label: lockedByOrder ? 'Buyurtma' : l10n.homeEaten,
                          background: AppPalette.accentContainer,
                          foreground: AppPalette.secondary,
                          icon: lockedByOrder
                              ? Icons.delivery_dining_rounded
                              : Icons.check_rounded,
                        )
                      else if (onLog != null)
                        Material(
                          color: AppPalette.primary,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: onLog,
                            child: const SizedBox(
                              width: 30,
                              height: 30,
                              child: Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: AppPalette.onPrimary,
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

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF3FAF6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.accent, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F3D2E),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppPalette.accentContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isEntry
                  ? Icons.check_circle_rounded
                  : Icons.delivery_dining_rounded,
              color: AppPalette.secondary,
              size: 24,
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
                    color: AppPalette.onSurfaceMuted,
                  ),
                ),
                if (isEntry) ...[
                  const SizedBox(height: 3),
                  Text(
                    'O ${formatGrams(entry!.proteinG)} · '
                    'Y ${formatGrams(entry!.fatG)} · '
                    'U ${formatGrams(entry!.carbsG)}',
                    style: text.labelSmall?.copyWith(
                      color: AppPalette.primary,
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
