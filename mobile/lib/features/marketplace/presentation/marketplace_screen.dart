import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_pull_to_refresh.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../profile/models/profile_models.dart';
import '../models/marketplace_models.dart';
import 'cart_screen.dart';

enum _MarketSort { fit, price, time, rating }

class _MarketFilters {
  const _MarketFilters({
    required this.kitchenId,
    required this.fitToday,
    required this.kcalRange,
    required this.priceRange,
    required this.minProtein,
    required this.minRating,
  });

  final int? kitchenId;
  final bool fitToday;
  final RangeValues kcalRange;
  final RangeValues priceRange;
  final double minProtein;
  final double minRating;

  int get activeCount {
    var count = 0;
    if (fitToday) count++;
    if (kcalRange.start > 50 || kcalRange.end < 1000) count++;
    if (priceRange.start > 3000 || priceRange.end < 50000) count++;
    if (minProtein > 0) count++;
    if (minRating > 0) count++;
    if (kitchenId != null) count++;
    return count;
  }
}

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({
    super.key,
    this.initialQuery = '',
    this.initialKitchenId,
  });

  final String initialQuery;
  final int? initialKitchenId;

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  late final TextEditingController _searchController;
  List<PartnerKitchen> _kitchens = const [];
  List<MenuItem> _items = const [];
  bool _loading = true;
  String? _error;
  _MarketSort _sort = _MarketSort.fit;
  late _MarketFilters _filters;
  double _remainingKcal = 0;
  double _remainingProtein = 0;
  double _targetKcal = 2000;
  String _budgetLevel = 'standard';
  String _homeHabit = 'balanced';
  bool _budgetOnly = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    _filters = _MarketFilters(
      kitchenId: widget.initialKitchenId,
      fitToday: false,
      kcalRange: const RangeValues(50, 1000),
      priceRange: const RangeValues(3000, 50000),
      minProtein: 0,
      minRating: 0,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final deps = AppScope.read(context).dependencies;
      final session = AppScope.read(context).session;
      final results = await Future.wait([
        deps.marketplaceRepository.getKitchens(),
        deps.marketplaceRepository.getMenuItems(),
      ]);
      final diary =
          await deps.diaryRepository.getDiary(dateOnly(DateTime.now()));
      if (!mounted) return;
      final profile = session.profile;
      final targetKcal = (profile?.effectiveTargetKcal ?? 2000).toDouble();
      final targetProtein = (profile?.effectiveProteinG ?? 120).toDouble();
      setState(() {
        _kitchens = results[0] as List<PartnerKitchen>;
        _items = results[1] as List<MenuItem>;
        _targetKcal = targetKcal;
        _remainingKcal =
            math.max(0.0, targetKcal - diary.consumedKcal);
        _remainingProtein =
            math.max(0.0, targetProtein - diary.consumedProtein);
        _budgetLevel = profile?.budgetLevel ?? 'standard';
        _homeHabit = profile?.homeCookingHabit ?? 'balanced';
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(context, error);
        _loading = false;
      });
    }
  }

  double get _effectiveRemainingKcal =>
      _remainingKcal > 0 ? _remainingKcal : _targetKcal * 0.3;

  double get _effectiveRemainingProtein =>
      _remainingProtein > 0 ? _remainingProtein : 30;

  Future<void> _updateOrderPreferences({
    String? budgetLevel,
    String? homeHabit,
  }) async {
    final nextBudget = budgetLevel ?? _budgetLevel;
    final nextHabit = homeHabit ?? _homeHabit;
    setState(() {
      _budgetLevel = nextBudget;
      _homeHabit = nextHabit;
    });
    final session = AppScope.read(context).session;
    final profile = session.profile;
    if (profile == null) return;
    try {
      await session.updateProfile(
        ProfileUpsertRequest.fromProfile(
          profile,
          budgetLevel: nextBudget,
          homeCookingHabit: nextHabit,
        ),
      );
    } catch (_) {
      // Preference filter still works locally even if offline.
    }
  }

  bool _fitsToday(MenuItem item) {
    return item.kcal <= _effectiveRemainingKcal * 1.15;
  }

  bool _fitsBudget(MenuItem item) {
    return switch (_budgetLevel) {
      'economy' => item.priceUzs <= 18000,
      'flexible' => item.priceUzs <= 45000,
      _ => item.priceUzs <= 30000,
    };
  }

  double _fitScore(MenuItem item) {
    final kcalDelta =
        (item.kcal - _effectiveRemainingKcal).abs() /
            _effectiveRemainingKcal;
    final proteinDelta =
        (item.proteinG - _effectiveRemainingProtein).abs() /
            _effectiveRemainingProtein;
    return kcalDelta + proteinDelta;
  }

  Map<int, PartnerKitchen> get _kitchenById => {
        for (final kitchen in _kitchens) kitchen.id: kitchen,
      };

  List<MenuItem> get _visibleItems {
    final query = _searchController.text.trim().toLowerCase();
    final kitchens = _kitchenById;
    final list = _items.where((item) {
      if (_filters.kitchenId != null &&
          item.kitchenId != _filters.kitchenId) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = [
          item.nameUz,
          item.descriptionUz,
          item.kitchenName,
          item.tags.join(' '),
          item.ingredientsUz.join(' '),
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      if (_filters.fitToday && !_fitsToday(item)) return false;
      if (_budgetOnly && !_fitsBudget(item)) return false;
      if (item.kcal < _filters.kcalRange.start ||
          item.kcal > _filters.kcalRange.end) {
        return false;
      }
      if (item.priceUzs < _filters.priceRange.start ||
          item.priceUzs > _filters.priceRange.end) {
        return false;
      }
      if (item.proteinG < _filters.minProtein) return false;
      final rating = kitchens[item.kitchenId]?.rating ?? 0;
      if (rating < _filters.minRating) return false;
      return true;
    }).toList();
    switch (_sort) {
      case _MarketSort.fit:
        list.sort((a, b) => _fitScore(a).compareTo(_fitScore(b)));
      case _MarketSort.price:
        list.sort((a, b) => a.priceUzs.compareTo(b.priceUzs));
      case _MarketSort.time:
        list.sort((a, b) => a.prepMinutes.compareTo(b.prepMinutes));
      case _MarketSort.rating:
        list.sort(
          (a, b) => (kitchens[b.kitchenId]?.rating ?? 0)
              .compareTo(kitchens[a.kitchenId]?.rating ?? 0),
        );
    }
    return list;
  }

  Future<void> _openFilters() async {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    var draft = _filters;
    final applied = await showModalBottomSheet<_MarketFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final update = (_MarketFilters next) =>
                setSheetState(() => draft = next);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.filtersTitle, style: text.titleMedium),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.fitToday),
                      value: draft.fitToday,
                      onChanged: (value) => update(
                        _MarketFilters(
                          kitchenId: draft.kitchenId,
                          fitToday: value,
                          kcalRange: draft.kcalRange,
                          priceRange: draft.priceRange,
                          minProtein: draft.minProtein,
                          minRating: draft.minRating,
                        ),
                      ),
                    ),
                    DropdownButtonFormField<int>(
                      value: draft.kitchenId ?? 0,
                      decoration: InputDecoration(labelText: l10n.chooseKitchen),
                      items: [
                        DropdownMenuItem(
                          value: 0,
                          child: Text(l10n.allKitchens),
                        ),
                        ..._kitchens.map(
                          (kitchen) => DropdownMenuItem(
                            value: kitchen.id,
                            child: Text(kitchen.nameUz),
                          ),
                        ),
                      ],
                      onChanged: (value) => update(
                        _MarketFilters(
                          kitchenId: value == null || value == 0 ? null : value,
                          fitToday: draft.fitToday,
                          kcalRange: draft.kcalRange,
                          priceRange: draft.priceRange,
                          minProtein: draft.minProtein,
                          minRating: draft.minRating,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${l10n.kcalRange}: '
                      '${formatInt(draft.kcalRange.start)}–'
                      '${formatInt(draft.kcalRange.end)} kcal',
                      style: text.labelLarge,
                    ),
                    RangeSlider(
                      values: draft.kcalRange,
                      min: 50,
                      max: 1000,
                      divisions: 38,
                      labels: RangeLabels(
                        formatInt(draft.kcalRange.start),
                        formatInt(draft.kcalRange.end),
                      ),
                      onChanged: (values) => update(
                        _MarketFilters(
                          kitchenId: draft.kitchenId,
                          fitToday: draft.fitToday,
                          kcalRange: values,
                          priceRange: draft.priceRange,
                          minProtein: draft.minProtein,
                          minRating: draft.minRating,
                        ),
                      ),
                    ),
                    Text(
                      '${l10n.minProtein} ${draft.minProtein.round()} g',
                      style: text.labelLarge,
                    ),
                    Slider(
                      value: draft.minProtein.clamp(0, 60),
                      min: 0,
                      max: 60,
                      divisions: 12,
                      label: '${draft.minProtein.round()} g',
                      onChanged: (value) => update(
                        _MarketFilters(
                          kitchenId: draft.kitchenId,
                          fitToday: draft.fitToday,
                          kcalRange: draft.kcalRange,
                          priceRange: draft.priceRange,
                          minProtein: value,
                          minRating: draft.minRating,
                        ),
                      ),
                    ),
                    Text(
                      '${l10n.minPrice} — ${l10n.maxPrice}',
                      style: text.labelLarge,
                    ),
                    Text(
                      '${formatUzs(draft.priceRange.start.round())} – '
                      '${formatUzs(draft.priceRange.end.round())}',
                      style: text.bodySmall,
                    ),
                    RangeSlider(
                      values: draft.priceRange,
                      min: 3000,
                      max: 50000,
                      divisions: 47,
                      labels: RangeLabels(
                        formatInt(draft.priceRange.start),
                        formatInt(draft.priceRange.end),
                      ),
                      onChanged: (values) => update(
                        _MarketFilters(
                          kitchenId: draft.kitchenId,
                          fitToday: draft.fitToday,
                          kcalRange: draft.kcalRange,
                          priceRange: values,
                          minProtein: draft.minProtein,
                          minRating: draft.minRating,
                        ),
                      ),
                    ),
                    Text(
                      '${l10n.minRating} ${draft.minRating.toStringAsFixed(1)}',
                      style: text.labelLarge,
                    ),
                    Slider(
                      value: draft.minRating.clamp(0, 5),
                      min: 0,
                      max: 5,
                      divisions: 10,
                      label: draft.minRating.toStringAsFixed(1),
                      onChanged: (value) => update(
                        _MarketFilters(
                          kitchenId: draft.kitchenId,
                          fitToday: draft.fitToday,
                          kcalRange: draft.kcalRange,
                          priceRange: draft.priceRange,
                          minProtein: draft.minProtein,
                          minRating: value,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(l10n.budgetLabel, style: text.labelLarge),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'economy',
                          label: Text(l10n.budgetEconomy),
                        ),
                        ButtonSegment(
                          value: 'standard',
                          label: Text(l10n.budgetStandard),
                        ),
                        ButtonSegment(
                          value: 'flexible',
                          label: Text(l10n.budgetFlexible),
                        ),
                      ],
                      selected: {_budgetLevel},
                      onSelectionChanged: (v) {
                        setSheetState(() {});
                        _updateOrderPreferences(budgetLevel: v.first);
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.homeCookingLabel, style: text.labelLarge),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'mostly_home',
                          label: Text(l10n.habitMostlyHome),
                        ),
                        ButtonSegment(
                          value: 'balanced',
                          label: Text(l10n.habitBalanced),
                        ),
                        ButtonSegment(
                          value: 'mostly_order',
                          label: Text(l10n.habitMostlyOrder),
                        ),
                      ],
                      selected: {_homeHabit},
                      onSelectionChanged: (v) {
                        setSheetState(() {});
                        _updateOrderPreferences(homeHabit: v.first);
                      },
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(draft),
                      child: Text(l10n.applyFilters),
                    ),
                    TextButton(
                      onPressed: () => update(
                        _MarketFilters(
                          kitchenId: null,
                          fitToday: false,
                          kcalRange: const RangeValues(50, 1000),
                          priceRange: const RangeValues(3000, 50000),
                          minProtein: 0,
                          minRating: 0,
                        ),
                      ),
                      child: Text(l10n.resetFilters),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (applied != null && mounted) {
      setState(() => _filters = applied);
    }
  }

  Future<void> _openItem(MenuItem item) async {
    final result = await showModalBottomSheet<({MenuItem item, int qty})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _MenuItemDetailSheet(item: item),
    );
    if (result == null || !mounted) return;
    await _addToCart(result.item, result.qty);
  }

  Future<void> _addToCart(MenuItem item, int quantity) async {
    final l10n = context.l10n;
    final cart = AppScope.read(context).cart;
    if (!item.inStock) {
      showAppSnackBar(context, l10n.outOfStock);
      return;
    }
    if (cart.canAdd(item)) {
      final added = cart.add(item, quantity: quantity);
      showAppSnackBar(
        context,
        added ? l10n.cartItemAdded : l10n.outOfStock,
      );
      return;
    }
    final replace = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.confirmTitle),
        content: Text(l10n.cartOtherKitchen),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (replace == true && mounted) {
      cart.replaceWith(item, quantity: quantity);
      showAppSnackBar(context, l10n.cartItemAdded);
    }
  }

  Future<void> _openCart() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const CartScreen()),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cart = AppScope.of(context).cart;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.marketTitle),
        actions: [
          IconButton(
            tooltip: l10n.cartTitle,
            onPressed: _openCart,
            icon: Badge(
              isLabelVisible: cart.totalCount > 0,
              label: Text('${cart.totalCount}'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
        ],
      ),
      body: _loading
          ? const CardSkeletonList(count: 5)
          : _error != null
              ? AppErrorView(message: _error!, onRetry: _load)
              : _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final items = _visibleItems;
    final kitchens = _kitchenById;
    return NutriPullToRefresh(
      onRefresh: _load,
      builder: (context, pullOffset, heroOpacity, _) => ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          PullFadeHeader(
            pullOffset: pullOffset,
            opacity: heroOpacity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: text.bodyMedium,
                  decoration: InputDecoration(
                    hintText: l10n.marketSearchHint,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    prefixIconConstraints: const BoxConstraints(minWidth: 38),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.resetFilters,
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          Row(
            children: [
              Icon(
                Icons.swap_vert_rounded,
                size: 17,
                color: context.nutri.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  l10n.sortBy,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium,
                ),
              ),
              SizedBox(
                height: 34,
                child: OutlinedButton.icon(
                  onPressed: _openFilters,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Badge(
                    isLabelVisible: _filters.activeCount > 0,
                    label: Text('${_filters.activeCount}'),
                    child: const Icon(Icons.tune_rounded, size: 16),
                  ),
                  label: Text(l10n.filtersTitle),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _sortChip(l10n.sortFit, _MarketSort.fit),
                _sortChip(l10n.sortPrice, _MarketSort.price),
                _sortChip(l10n.sortTime, _MarketSort.time),
                _sortChip(l10n.sortRating, _MarketSort.rating),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(l10n.budgetFit),
                    selected: _budgetOnly,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onSelected: (v) => setState(() => _budgetOnly = v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SectionHeader(title: l10n.kitchensTitle),
          SizedBox(
            height: 98,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _kitchens.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final kitchen = _kitchens[index];
                final selected = _filters.kitchenId == kitchen.id;
                return SizedBox(
                  width: 208,
                  child: Card(
                    color: selected
                        ? context.colors.primaryContainer
                        : context.colors.surface,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          final nextId =
                              selected ? null : kitchen.id;
                          _filters = _MarketFilters(
                            kitchenId: nextId,
                            fitToday: _filters.fitToday,
                            kcalRange: _filters.kcalRange,
                            priceRange: _filters.priceRange,
                            minProtein: _filters.minProtein,
                            minRating: _filters.minRating,
                          );
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kitchen.nameUz,
                              style: text.labelLarge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xFFB8860B),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '${kitchen.rating.toStringAsFixed(1)} '
                                  '(${kitchen.ratingCount})',
                                  style: text.labelSmall,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${kitchen.deliveryMinutesMin}–'
                                    '${kitchen.deliveryMinutesMax} daq',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.labelSmall,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              kitchen.addressUz,
                              style: text.labelSmall?.copyWith(
                                color: context.nutri.muted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(title: l10n.menuTitle),
          if (items.isEmpty)
            AppEmptyState(
              icon: Icons.search_off_rounded,
              title: l10n.searchNoResults,
              actionLabel: l10n.resetFilters,
              onAction: () {
                _searchController.clear();
                setState(() {
                  _filters = const _MarketFilters(
                    kitchenId: null,
                    fitToday: false,
                    kcalRange: RangeValues(50, 1000),
                    priceRange: RangeValues(3000, 50000),
                    minProtein: 0,
                    minRating: 0,
                  );
                });
              },
            )
          else
            ...items.map(
              (item) => _MenuItemCard(
                item: item,
                kitchen: kitchens[item.kitchenId],
                fitsToday: _fitsToday(item),
                fitsBudget: _fitsBudget(item),
                onTap: () => _openItem(item),
                onAdd: () => _openItem(item),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sortChip(String label, _MarketSort sort) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: _sort == sort,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        onSelected: (_) => setState(() => _sort = sort),
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  const _MenuItemCard({
    required this.item,
    required this.kitchen,
    required this.fitsToday,
    required this.fitsBudget,
    required this.onTap,
    required this.onAdd,
  });

  final MenuItem item;
  final PartnerKitchen? kitchen;
  final bool fitsToday;
  final bool fitsBudget;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final rating = kitchen?.rating;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MealThumbnail(
                  label: item.nameUz,
                  imageUrl: item.imageUrl,
                  width: 58,
                  height: 58,
                  radius: 14,
                  icon: Icons.restaurant_rounded,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.nameUz,
                              style: text.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (rating != null)
                            Text(
                              '★ ${rating.toStringAsFixed(1)}',
                              style: text.labelSmall,
                            ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        item.kitchenName,
                        style: text.labelSmall?.copyWith(
                          color: context.nutri.muted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${formatGrams(item.weightG)} · '
                        '${formatKcal(item.kcal)} · '
                        '${formatUzs(item.priceUzs)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelMedium?.copyWith(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'O ${formatGrams(item.proteinG)} · '
                        'Y ${formatGrams(item.fatG)} · '
                        'U ${formatGrams(item.carbsG)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall,
                      ),
                      if (fitsToday || fitsBudget || item.remainingStock > 0) ...[
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 4,
                          runSpacing: 3,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (fitsToday)
                              AppPill(
                                label: l10n.fitToday,
                                background: context.nutri.accentContainer,
                                foreground: context.colors.secondary,
                                icon: Icons.check_circle_outline_rounded,
                              ),
                            if (fitsBudget)
                              AppPill(
                                label: l10n.budgetFit,
                                background: context.nutri.infoContainer,
                                foreground: context.nutri.info,
                              ),
                            if (item.remainingStock > 0)
                              AppPill(
                                label: l10n.remainingStock(item.remainingStock),
                                background: context.colors.surfaceVariant,
                                foreground: context.nutri.muted,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  width: 34,
                  height: 34,
                  child: IconButton.filledTonal(
                    tooltip: item.inStock ? l10n.addToCart : l10n.outOfStock,
                    padding: EdgeInsets.zero,
                    onPressed: item.inStock ? onAdd : null,
                    icon: Icon(
                      item.inStock
                          ? Icons.add_rounded
                          : Icons.remove_circle_outline_rounded,
                      size: 18,
                    ),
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

class _MenuItemDetailSheet extends StatefulWidget {
  const _MenuItemDetailSheet({required this.item});

  final MenuItem item;

  @override
  State<_MenuItemDetailSheet> createState() => _MenuItemDetailSheetState();
}

class _MenuItemDetailSheetState extends State<_MenuItemDetailSheet> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final item = widget.item;
    final maxQty = math.max(1, item.remainingStock);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            MealThumbnail(
              label: item.nameUz,
              imageUrl: item.imageUrl,
              width: double.infinity,
              height: 170,
              radius: 16,
              icon: Icons.restaurant_rounded,
            ),
            const SizedBox(height: 12),
            Text(item.nameUz, style: text.titleLarge),
            const SizedBox(height: 2),
            Text(
              item.kitchenName,
              style: text.bodySmall?.copyWith(color: context.nutri.muted),
            ),
            const SizedBox(height: 8),
            Text(item.descriptionUz, style: text.bodyMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                AppPill(
                  label: formatGrams(item.weightG),
                  background: context.colors.surfaceContainerHighest,
                  foreground: context.colors.onSurface,
                ),
                AppPill(
                  label: formatKcal(item.kcal),
                  background: context.nutri.accentContainer,
                  foreground: context.colors.secondary,
                ),
                AppPill(
                  label: formatUzs(item.priceUzs),
                  background: context.colors.primaryContainer,
                  foreground: context.colors.primary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'O ${formatGrams(item.proteinG)} · '
              'Y ${formatGrams(item.fatG)} · '
              'U ${formatGrams(item.carbsG)}',
              style: text.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.remainingStock(item.remainingStock),
              style: text.bodySmall?.copyWith(
                color: item.remainingStock > 0
                    ? context.nutri.muted
                    : context.nutri.warning,
              ),
            ),
            const SizedBox(height: 12),
            Text(l10n.ingredientsLabel, style: text.labelLarge),
            const SizedBox(height: 4),
            Text(item.ingredientsUz.join(' · '), style: text.bodySmall),
            if (item.allergens.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l10n.allergensTitle,
                style: text.labelLarge?.copyWith(color: context.nutri.warning),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: item.allergens
                    .map(
                      (allergen) => AppPill(
                        label: allergen,
                        background: context.nutri.warningContainer,
                        foreground: context.nutri.warning,
                        icon: Icons.warning_amber_rounded,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(l10n.qtyLabel, style: text.labelLarge),
                ),
                IconButton.filledTonal(
                  tooltip: l10n.remove,
                  onPressed:
                      _qty > 1 ? () => setState(() => _qty--) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    '$_qty',
                    textAlign: TextAlign.center,
                    style: text.titleMedium,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: l10n.add,
                  onPressed: _qty < maxQty
                      ? () => setState(() => _qty++)
                      : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${l10n.total}: ${formatUzs(item.priceUzs * _qty)}',
              style: text.titleSmall,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: item.inStock
                  ? () => Navigator.of(context).pop((item: item, qty: _qty))
                  : null,
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: Text(
                item.inStock ? l10n.addToCart : l10n.outOfStock,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
