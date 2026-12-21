import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/dish_models.dart';
import 'dish_detail_screen.dart';

class DishSearchScreen extends StatefulWidget {
  const DishSearchScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<DishSearchScreen> createState() => _DishSearchScreenState();
}

class _DishSearchScreenState extends State<DishSearchScreen> {
  late final TextEditingController _searchController;
  Timer? _debounce;
  List<DishSummary> _items = const [];
  bool _loading = true;
  String? _error;
  String? _category;
  bool _verifiedOnly = false;
  double? _maxKcal;
  String? _budgetLevel;
  final Set<String> _excludedAllergens = {};

  static const _categories = [
    '',
    'nonushta',
    'asosiy_taom',
    'shorva',
    'salat',
    'pishiriq',
    'ichimlik',
    'tamaddi',
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), _load);
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = AppScope.read(context).dependencies.dishRepository;
      final result = await repo.searchDishes(
        query: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        category: _category,
        verifiedOnly: _verifiedOnly,
        maxKcalPer100g: _maxKcal,
        excludeAllergens: _excludedAllergens.toList(),
        limit: 50,
      );
      if (!mounted) return;
      setState(() {
        _items = result.items;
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

  Future<void> _openFilters() async {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final allergens = [
      l10n.restrictionDairy,
      l10n.restrictionNuts,
      l10n.restrictionEggs,
      l10n.restrictionFish,
    ];
    var verifiedOnly = _verifiedOnly;
    var maxKcal = _maxKcal ?? 300;
    var enabledMaxKcal = _maxKcal != null;
    var budgetLevel = _budgetLevel;
    final excluded = {..._excludedAllergens};
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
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
                      title: Text(l10n.verifiedOnly),
                      value: verifiedOnly,
                      onChanged: (value) =>
                          setSheetState(() => verifiedOnly = value),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${l10n.kcalPer100g}: ${formatInt(maxKcal)} kcal',
                      ),
                      value: enabledMaxKcal,
                      onChanged: (value) =>
                          setSheetState(() => enabledMaxKcal = value),
                    ),
                    Slider(
                      value: maxKcal.clamp(60, 400),
                      min: 60,
                      max: 400,
                      divisions: 34,
                      label: '${formatInt(maxKcal)} kcal',
                      onChanged: enabledMaxKcal
                          ? (value) => setSheetState(() => maxKcal = value)
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.excludeAllergens, style: text.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: allergens.map((item) {
                        return FilterChip(
                          label: Text(item),
                          selected: excluded.contains(item),
                          onSelected: (selected) {
                            setSheetState(() {
                              if (selected) {
                                excluded.add(item);
                              } else {
                                excluded.remove(item);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(l10n.budgetLabel, style: text.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text(l10n.budgetEconomy),
                          selected: budgetLevel == 'economy',
                          onSelected: (v) => setSheetState(
                            () => budgetLevel = v ? 'economy' : null,
                          ),
                        ),
                        ChoiceChip(
                          label: Text(l10n.budgetStandard),
                          selected: budgetLevel == 'standard',
                          onSelected: (v) => setSheetState(
                            () => budgetLevel = v ? 'standard' : null,
                          ),
                        ),
                        ChoiceChip(
                          label: Text(l10n.budgetFlexible),
                          selected: budgetLevel == 'flexible',
                          onSelected: (v) => setSheetState(
                            () => budgetLevel = v ? 'flexible' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      child: Text(l10n.applyFilters),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => setSheetState(() {
                        verifiedOnly = false;
                        enabledMaxKcal = false;
                        maxKcal = 300;
                        budgetLevel = null;
                        excluded.clear();
                      }),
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
    if (applied == true && mounted) {
      setState(() {
        _verifiedOnly = verifiedOnly;
        _maxKcal = enabledMaxKcal ? maxKcal : null;
        _budgetLevel = budgetLevel;
        _excludedAllergens
          ..clear()
          ..addAll(excluded);
      });
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dishesTitle),
        actions: [
          IconButton(
            tooltip: l10n.filtersTitle,
            onPressed: _openFilters,
            icon: Badge(
              isLabelVisible: _verifiedOnly ||
                  _maxKcal != null ||
                  _budgetLevel != null ||
                  _excludedAllergens.isNotEmpty,
              smallSize: 8,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              onSubmitted: (_) => _load(),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.searchDishesHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.resetFilters,
                        onPressed: () {
                          _searchController.clear();
                          _load();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final wire = _categories[index];
                final selected = (_category ?? '') == wire;
                return ChoiceChip(
                  label: Text(
                    wire.isEmpty
                        ? l10n.categoryAll
                        : dishCategoryLabel(l10n, wire),
                  ),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _category = wire.isEmpty ? null : wire);
                    _load();
                  },
                );
              },
            ),
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    if (_loading) return const CardSkeletonList(count: 5);
    if (_error != null) {
      return AppErrorView(message: _error!, onRetry: _load);
    }
    final filteredItems = _budgetLevel == null
        ? _items
        : _items.where((dish) {
            return switch (_budgetLevel) {
              'economy' => dish.estimatedCostUzs <= 18000,
              'standard' => dish.estimatedCostUzs <= 30000,
              _ => true,
            };
          }).toList();
    if (filteredItems.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: l10n.noDishes,
        message: l10n.searchNoResults,
        actionLabel: l10n.resetFilters,
        onAction: () {
          _searchController.clear();
          setState(() {
            _category = null;
            _verifiedOnly = false;
            _maxKcal = null;
            _budgetLevel = null;
            _excludedAllergens.clear();
          });
          _load();
        },
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: filteredItems.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _DishCard(
          dish: filteredItems[index],
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DishDetailScreen(dishId: filteredItems[index].id),
            ),
          ),
        ),
      ),
    );
  }
}

class _DishCard extends StatelessWidget {
  const _DishCard({required this.dish, required this.onTap});

  final DishSummary dish;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MealThumbnail(
                label: context.foodName(
                  dish.nameUz,
                  slug: dish.slug,
                  nameRu: dish.nameRu,
                  nameEn: dish.nameEn,
                ),
                slug: dish.slug,
                imageUrl: dish.imageUrl,
                width: 68,
                height: 68,
                radius: 12,
                icon: Icons.restaurant_menu_rounded,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.foodName(
                              dish.nameUz,
                              slug: dish.slug,
                              nameRu: dish.nameRu,
                              nameEn: dish.nameEn,
                            ),
                            style: text.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (dish.verifiedByDietitian)
                          Tooltip(
                            message: l10n.verified,
                            child: Icon(
                              Icons.verified_rounded,
                              size: 18,
                              color: context.colors.primary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${context.nutrition.grams(dish.defaultPortionG)} · '
                      '${context.nutrition.kcal(dish.defaultPortionKcal)} · '
                      '${formatUzs(dish.estimatedCostUzs)}',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${l10n.protein} ${formatDecimalTrimmed(dish.proteinGPer100g)}g · '
                      '${l10n.fat} ${formatDecimalTrimmed(dish.fatGPer100g)}g · '
                      '${l10n.carbs} ${formatDecimalTrimmed(dish.carbsGPer100g)}g '
                      '(${l10n.nutritionPer100g})',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        AppPill(
                          label: dishCategoryLabel(l10n, dish.category),
                          background: context.colors.surfaceContainerHighest,
                          foreground: context.nutri.muted,
                        ),
                        if (dish.prepTimeMin > 0)
                          AppPill(
                            label: '${dish.prepTimeMin} daq',
                            background: context.nutri.infoContainer,
                            foreground: context.nutri.info,
                            icon: Icons.schedule_rounded,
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
