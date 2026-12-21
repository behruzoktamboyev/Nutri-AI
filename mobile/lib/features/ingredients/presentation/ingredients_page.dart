import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/scaling/app_scale_tokens.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../plan/models/plan_models.dart';
import '../domain/ingredient.dart';
import '../domain/ingredient_catalog.dart';
import 'ingredient_tile.dart';
import 'ingredients_page_args.dart';
import 'mix_ingredients_sheet.dart';
import 'selected_ingredients_strip.dart';

class IngredientsPage extends StatefulWidget {
  const IngredientsPage({
    super.key,
    this.initialPlan,
    this.args = const IngredientsPageArgs(),
  });

  final MealPlan? initialPlan;
  final IngredientsPageArgs args;

  @override
  State<IngredientsPage> createState() => _IngredientsPageState();
}

class _IngredientsPageState extends State<IngredientsPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final Map<String, ValueNotifier<bool>> _selection = {};
  final ValueNotifier<Set<String>> _selectedIds = ValueNotifier(const {});
  Timer? _debounce;
  String _query = '';
  IngredientCategory? _category;
  List<String> _unmatched = const [];
  bool _planPreselected = false;

  @override
  void initState() {
    super.initState();
    for (final ingredient in IngredientCatalog.all) {
      _selection[ingredient.id] = ValueNotifier(false);
    }
    _initializeSelection();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.args.autoMix && _selectedIds.value.isNotEmpty) {
        _openMix();
      }
    });
  }

  void _initializeSelection() {
    final selected = <String>{};
    final unmatched = <String>[];
    for (final id in widget.args.preselectedIds) {
      final ingredient =
          IngredientCatalog.byId(id) ?? IngredientCatalog.bySlug(id);
      if (ingredient != null) {
        selected.add(ingredient.id);
      } else if (id.trim().isNotEmpty) {
        unmatched.add(id.trim());
      }
    }
    for (final term in widget.args.unmatchedTerms) {
      final trimmed = term.trim();
      if (trimmed.isNotEmpty && !unmatched.contains(trimmed))
        unmatched.add(trimmed);
    }

    final plan = widget.initialPlan;
    if (plan != null) {
      final names = <String>{
        ...plan.groceries.map((item) => item.nameUz),
        for (final day in plan.days)
          for (final item in day.items)
            for (final ing in item.ingredients) ing.nameUz,
      };
      var matchedAny = false;
      for (final name in names) {
        if (name.trim().isEmpty) continue;
        final found = IngredientCatalog.findByNameOrSlug(name);
        if (found != null) {
          selected.add(found.id);
          matchedAny = true;
        } else if (!unmatched.contains(name.trim())) {
          unmatched.add(name.trim());
        }
      }
      _planPreselected = matchedAny;
    }

    _unmatched = List.unmodifiable(unmatched);
    _selectedIds.value = Set.unmodifiable(selected);
    for (final id in selected) {
      _selection[id]?.value = true;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    for (final notifier in _selection.values) {
      notifier.dispose();
    }
    _selectedIds.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      setState(() => _query = value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  void _toggle(Ingredient ingredient) {
    final notifier = _selection[ingredient.id];
    if (notifier == null) return;
    final next = !notifier.value;
    notifier.value = next;
    final current = {..._selectedIds.value};
    if (next) {
      current.add(ingredient.id);
    } else {
      current.remove(ingredient.id);
    }
    _selectedIds.value = Set.unmodifiable(current);
  }

  void _remove(Ingredient ingredient) {
    _selection[ingredient.id]?.value = false;
    final current = {..._selectedIds.value}..remove(ingredient.id);
    _selectedIds.value = Set.unmodifiable(current);
  }

  void _clearSelection() {
    for (final notifier in _selection.values) {
      notifier.value = false;
    }
    _selectedIds.value = const {};
    setState(() => _unmatched = const []);
  }

  List<Ingredient> _selectedIngredients() {
    final ids = _selectedIds.value;
    return IngredientCatalog.all
        .where((item) => ids.contains(item.id))
        .toList();
  }

  Future<void> _openMix() async {
    final selected = _selectedIngredients();
    if (selected.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => MixIngredientsSheet(ingredients: selected),
    );
  }

  List<Ingredient> _filtered() {
    final byCategory = _category == null
        ? IngredientCatalog.all
        : IngredientCatalog.all
            .where((item) => item.category == _category)
            .toList();
    if (_query.trim().isEmpty) return byCategory;
    final matches = IngredientCatalog.search(_query).map((e) => e.id).toSet();
    return byCategory.where((item) => matches.contains(item.id)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sc = context.sc;
    final items = _filtered();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ingredientsTitle)),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              sc.gap(12),
              sc.gap(8),
              sc.gap(12),
              sc.gap(6),
            ),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.ingredientsSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.ingredientsResetSearch,
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: sc.gap(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _CategoryChip(
                  label: l10n.categoryAll,
                  selected: _category == null,
                  onTap: () => setState(() => _category = null),
                ),
                for (final category in IngredientCategory.values)
                  _CategoryChip(
                    label: category.label(l10n),
                    selected: _category == category,
                    onTap: () => setState(() => _category = category),
                  ),
              ],
            ),
          ),
          if (_planPreselected)
            Padding(
              padding: EdgeInsets.fromLTRB(
                sc.gap(12),
                sc.gap(6),
                sc.gap(12),
                0,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.shopping_basket_outlined,
                    size: sc.s(15, min: 13, max: 18),
                    color: context.colors.primary,
                  ),
                  SizedBox(width: sc.gap(6)),
                  Expanded(
                    child: Text(
                      l10n.ingredientsPlanPreselected,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
            ),
          ValueListenableBuilder<Set<String>>(
            valueListenable: _selectedIds,
            builder: (context, ids, _) {
              final selected = IngredientCatalog.all
                  .where((i) => ids.contains(i.id))
                  .toList();
              return SelectedIngredientsStrip(
                selected: selected,
                unmatchedTerms: _unmatched,
                onRemove: _remove,
                onClear: _clearSelection,
              );
            },
          ),
          Expanded(
            child: items.isEmpty
                ? AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: l10n.ingredientsSearchEmptyTitle,
                    message: l10n.ingredientsSearchEmptyBody,
                    actionLabel: l10n.ingredientsResetSearch,
                    onAction: _clearSearch,
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final columns = width >= 520
                          ? 4
                          : width < 340
                              ? 2
                              : 3;
                      final hPad = sc.gap(12);
                      final spacing = sc.gap(8);
                      final cardWidth =
                          (width - hPad * 2 - spacing * (columns - 1)) /
                              columns;
                      final mainExtent = cardWidth * 0.92 +
                          sc.gap(4) +
                          sc.lineHeight(12, 1.25) * 2 +
                          sc.gap(5) * 2;
                      return GridView.builder(
                        padding: EdgeInsets.fromLTRB(
                          hPad,
                          sc.gap(8),
                          hPad,
                          sc.gap(104),
                        ),
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        cacheExtent: 350,
                        addAutomaticKeepAlives: false,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: spacing,
                          crossAxisSpacing: spacing,
                          mainAxisExtent: mainExtent,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final ingredient = items[index];
                          final notifier = _selection[ingredient.id]!;
                          return RepaintBoundary(
                            child: IngredientTile(
                              key: ValueKey('ingredient-${ingredient.id}'),
                              ingredient: ingredient,
                              selected: notifier,
                              onTap: () => _toggle(ingredient),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: ValueListenableBuilder<Set<String>>(
          valueListenable: _selectedIds,
          builder: (context, ids, _) {
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: ids.isEmpty
                  ? const SizedBox.shrink(key: ValueKey('mix-empty'))
                  : Padding(
                      key: const ValueKey('mix-ready'),
                      padding: EdgeInsets.fromLTRB(
                        sc.gap(12),
                        sc.gap(4),
                        sc.gap(12),
                        sc.gap(8),
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: sc.tap(48),
                        ),
                        child: FilledButton.icon(
                          onPressed: _openMix,
                          icon: const Icon(Icons.auto_awesome_rounded),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.ingredientsMixCta('${ids.length}'),
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: context.sc.gap(6)),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
