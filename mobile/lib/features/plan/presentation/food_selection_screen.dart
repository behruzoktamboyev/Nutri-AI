import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/food_match.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../dishes/models/dish_models.dart';
import '../../marketplace/models/marketplace_models.dart';
import '../../marketplace/presentation/cart_controller.dart';
import '../../marketplace/presentation/cart_screen.dart';
import '../models/plan_models.dart';

class _IngredientNeed {
  const _IngredientNeed({required this.name, required this.amountG});

  final String name;
  final double amountG;

  _IngredientNeed copyWith({double? amountG}) {
    return _IngredientNeed(name: name, amountG: amountG ?? this.amountG);
  }
}

class FoodSelectionScreen extends StatefulWidget {
  const FoodSelectionScreen({super.key, this.initialPlan});

  final MealPlan? initialPlan;

  @override
  State<FoodSelectionScreen> createState() => _FoodSelectionScreenState();
}

class _FoodSelectionScreenState extends State<FoodSelectionScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  MealPlan? _plan;
  List<DishSummary> _dishes = const [];
  bool _loadingDishes = true;
  String? _dishesError;

  final Set<int> _selectedIds = {};
  final Map<int, DishDetail> _details = {};
  final Set<int> _loadingDetailIds = {};

  Map<String, _IngredientNeed> _needs = {};
  Set<String> _pantry = {};

  List<MenuItem> _menuItems = const [];
  bool _menuLoaded = false;
  bool _loadingMenu = false;
  bool _ordering = false;
  bool _togglingAvailability = false;

  CartController? _cart;

  @override
  void initState() {
    super.initState();
    _plan = widget.initialPlan;
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _cart?.removeListener(_onCartChanged);
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    if (!mounted) return;
    final scope = AppScope.read(context);
    _cart = scope.cart..addListener(_onCartChanged);
    _pantry = scope.dependencies.preferencesStorage
        .readAvailableIngredients(scope.session.user?.id ?? 0);
    unawaited(_searchDishes());
    unawaited(_loadMenuItems());
    try {
      final plan = await scope.dependencies.planRepository.getActivePlan();
      if (!mounted) return;
      if (plan != null) setState(() => _plan = plan);
    } catch (_) {
      // Keep the initial plan when refresh fails.
    }
  }

  Future<void> _searchDishes() async {
    if (!mounted) return;
    setState(() {
      _loadingDishes = true;
      _dishesError = null;
    });
    try {
      final result =
          await AppScope.read(context).dependencies.dishRepository.searchDishes(
                query: _searchController.text.trim().isEmpty
                    ? null
                    : _searchController.text.trim(),
                limit: 50,
              );
      if (!mounted) return;
      setState(() {
        _dishes = result.items;
        _loadingDishes = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _dishesError = apiErrorMessage(context, error);
        _loadingDishes = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), _searchDishes);
  }

  Future<void> _loadMenuItems() async {
    if (_loadingMenu) return;
    if (!mounted) return;
    setState(() => _loadingMenu = true);
    try {
      final items = await AppScope.read(context)
          .dependencies
          .marketplaceRepository
          .getMenuItems();
      if (!mounted) return;
      setState(() {
        _menuItems = items;
        _menuLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      _menuLoaded = false;
    } finally {
      if (mounted) setState(() => _loadingMenu = false);
    }
  }

  Future<void> _toggleDish(DishSummary dish) async {
    if (_selectedIds.contains(dish.id)) {
      setState(() {
        _selectedIds.remove(dish.id);
        _recomputeNeeds();
      });
      return;
    }

    setState(() => _selectedIds.add(dish.id));
    if (_details.containsKey(dish.id)) {
      setState(_recomputeNeeds);
      return;
    }

    setState(() => _loadingDetailIds.add(dish.id));
    try {
      final detail = await AppScope.read(context)
          .dependencies
          .dishRepository
          .getDish(dish.id);
      if (!mounted) return;
      setState(() {
        if (_selectedIds.contains(dish.id)) {
          _details[dish.id] = detail;
        }
        _recomputeNeeds();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _selectedIds.remove(dish.id));
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _loadingDetailIds.remove(dish.id));
    }
  }

  void _recomputeNeeds() {
    final map = <String, _IngredientNeed>{};
    for (final id in _selectedIds) {
      final detail = _details[id];
      if (detail == null) continue;
      for (final ingredient in detail.ingredients) {
        final key = normalizeFoodName(ingredient.ingredientNameUz);
        final existing = map[key];
        if (existing == null) {
          map[key] = _IngredientNeed(
            name: ingredient.ingredientNameUz,
            amountG: ingredient.weightG,
          );
        } else {
          map[key] = existing.copyWith(
            amountG: existing.amountG + ingredient.weightG,
          );
        }
      }
    }
    final entries = map.entries.toList()
      ..sort((a, b) => a.value.name.compareTo(b.value.name));
    _needs = Map<String, _IngredientNeed>.fromEntries(entries);
  }

  bool _isAvailable(String name) {
    if (_pantry.any((item) => foodNamesMatch(item, name))) return true;
    final plan = _plan;
    if (plan == null) return false;
    for (final grocery in plan.groceries) {
      if (grocery.checked && foodNamesMatch(grocery.nameUz, name)) {
        return true;
      }
    }
    return false;
  }

  Future<void> _toggleAvailable(_IngredientNeed need) async {
    if (_togglingAvailability) return;
    final l10n = context.l10n;
    final scope = AppScope.read(context);
    final currentlyAvailable = _isAvailable(need.name);
    setState(() => _togglingAvailability = true);
    try {
      if (currentlyAvailable) {
        _pantry.removeWhere((item) => foodNamesMatch(item, need.name));
      } else {
        _pantry.add(normalizeFoodName(need.name));
      }
      final userId = scope.session.user?.id ?? 0;
      await scope.dependencies.preferencesStorage
          .writeAvailableIngredients(userId, _pantry);

      var plan = _plan;
      if (plan != null) {
        GroceryItem? target;
        for (final grocery in plan.groceries) {
          if (foodNamesMatch(grocery.nameUz, need.name)) {
            target = grocery;
            break;
          }
        }
        if (target != null && target.checked == currentlyAvailable) {
          try {
            plan = await scope.dependencies.planRepository.toggleGrocery(
              plan: plan,
              groceryName: target.nameUz,
            );
          } catch (_) {
            // Pantry log is still saved even if the plan toggle fails.
          }
        }
      }
      if (!mounted) return;
      setState(() => _plan = plan);
      showAppSnackBar(
        context,
        currentlyAvailable ? l10n.pantryRemoved : l10n.pantryAvailableSaved,
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _togglingAvailability = false);
    }
  }

  MenuItem? _bestMarketMatch(String ingredientName) {
    final matches = _menuItems
        .where(
          (item) =>
              item.inStock &&
              item.ingredientsUz.any(
                (ingredient) => foodNamesMatch(ingredient, ingredientName),
              ),
        )
        .toList();
    if (matches.isEmpty) return null;
    final cartKitchen = _cart?.kitchenId;
    matches.sort((a, b) {
      if (cartKitchen != null) {
        final aSame = a.kitchenId == cartKitchen ? 0 : 1;
        final bSame = b.kitchenId == cartKitchen ? 0 : 1;
        if (aSame != bSame) return aSame.compareTo(bSame);
      }
      return a.priceUzs.compareTo(b.priceUzs);
    });
    return matches.first;
  }

  Future<bool> _confirmReplaceCart() async {
    final l10n = context.l10n;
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
    return replace == true;
  }

  Future<bool> _addMenuItemToCart(MenuItem item) async {
    final cart = _cart;
    if (cart == null) return false;
    final l10n = context.l10n;
    if (!item.inStock) {
      showAppSnackBar(context, l10n.outOfStock);
      return false;
    }
    if (cart.canAdd(item)) {
      final already = cart.lines.any((line) => line.item.id == item.id);
      if (!already) cart.add(item);
      return true;
    }
    final replace = await _confirmReplaceCart();
    if (!replace || !mounted) return false;
    cart.replaceWith(item);
    return true;
  }

  Future<void> _orderIngredient(_IngredientNeed need) async {
    if (_ordering) return;
    final l10n = context.l10n;
    setState(() => _ordering = true);
    try {
      if (!_menuLoaded) await _loadMenuItems();
      if (!mounted) return;
      final match = _bestMarketMatch(need.name);
      if (match == null) {
        showAppSnackBar(context, l10n.ingredientNotInMarket);
        return;
      }
      final added = await _addMenuItemToCart(match);
      if (!mounted) return;
      if (added) {
        showAppSnackBar(context, l10n.ingredientAddedToCart(match.nameUz));
      }
    } finally {
      if (mounted) setState(() => _ordering = false);
    }
  }

  Future<void> _orderAllMissing() async {
    if (_ordering) return;
    final missing =
        _needs.values.where((need) => !_isAvailable(need.name)).toList();
    if (missing.isEmpty) return;
    final l10n = context.l10n;
    setState(() => _ordering = true);
    try {
      if (!_menuLoaded) await _loadMenuItems();
      if (!mounted) return;
      final chosen = <int, MenuItem>{};
      for (final need in missing) {
        final match = _bestMarketMatch(need.name);
        if (match != null) {
          chosen.putIfAbsent(match.id, () => match);
        }
      }
      if (chosen.isEmpty) {
        showAppSnackBar(context, l10n.ingredientNotInMarket);
        return;
      }
      final cart = _cart;
      if (cart == null) return;

      final preferredKitchen = cart.kitchenId ?? chosen.values.first.kitchenId;
      var candidates = chosen.values
          .where((item) => item.kitchenId == preferredKitchen)
          .toList();
      if (candidates.isEmpty) {
        candidates = chosen.values.toList();
      }
      if (!cart.isEmpty && cart.kitchenId != candidates.first.kitchenId) {
        final replace = await _confirmReplaceCart();
        if (!replace || !mounted) return;
        cart.replaceWith(candidates.first);
        for (final item in candidates.skip(1)) {
          if (!cart.lines.any((line) => line.item.id == item.id)) {
            cart.add(item);
          }
        }
      } else {
        for (final item in candidates) {
          if (!cart.lines.any((line) => line.item.id == item.id)) {
            cart.add(item);
          }
        }
      }
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const CartScreen()),
      );
    } finally {
      if (mounted) setState(() => _ordering = false);
    }
  }

  Future<void> _openCart() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const CartScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final cart = _cart;
    final computing = _selectedIds.any((id) => !_details.containsKey(id));
    final missing =
        _needs.values.where((need) => !_isAvailable(need.name)).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.pickFoodsTitle)),
      bottomNavigationBar: _selectedIds.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (computing)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: LinearProgressIndicator(),
                    )
                  else if (missing.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.missingIngredientsCount(missing.length),
                          style: text.labelMedium?.copyWith(
                            color: context.nutri.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: context.colors.secondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.allIngredientsAvailable,
                              style: text.labelMedium?.copyWith(
                                color: context.colors.secondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      if (cart != null &&
                          !cart.isEmpty &&
                          !computing &&
                          missing.isNotEmpty) ...[
                        OutlinedButton.icon(
                          onPressed: _openCart,
                          icon: const Icon(Icons.shopping_cart_outlined),
                          label: Text(
                            '${l10n.cartTitle} (${cart.totalCount})',
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (!computing && missing.isNotEmpty)
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _ordering ? null : _orderAllMissing,
                            icon: _ordering
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.add_shopping_cart_rounded),
                            label: Text(l10n.orderMissingButton),
                          ),
                        )
                      else if (!computing &&
                          missing.isEmpty &&
                          cart != null &&
                          !cart.isEmpty)
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _openCart,
                            icon: const Icon(Icons.shopping_cart_outlined),
                            label: Text(
                              '${l10n.cartTitle} (${cart.totalCount})',
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          Text(
            l10n.pickFoodsHint,
            style: text.bodySmall?.copyWith(color: context.nutri.muted),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.searchDishHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.close,
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.requiredIngredients,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (_selectedIds.isNotEmpty)
                Text(
                  l10n.foodsSelectedCount(_selectedIds.length),
                  style: text.labelSmall?.copyWith(color: context.nutri.muted),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_selectedIds.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.restaurant_menu_rounded,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.ingredientsWillAppear,
                        style: text.bodySmall?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (computing && _needs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(),
            )
          else
            ..._needs.values.map(
              (need) => _IngredientCard(
                need: need,
                available: _isAvailable(need.name),
                ordering: _ordering,
                toggling: _togglingAvailability,
                onToggleAvailable: () => _toggleAvailable(need),
                onOrder: () => _orderIngredient(need),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            l10n.dishesLabel,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_loadingDishes && _dishes.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_dishesError != null && _dishes.isEmpty)
            AppErrorView(message: _dishesError!, onRetry: _searchDishes)
          else if (_dishes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  l10n.searchNoResults,
                  style: text.bodySmall?.copyWith(color: context.nutri.muted),
                ),
              ),
            )
          else
            ..._dishes.map(
              (dish) => _DishPickCard(
                dish: dish,
                selected: _selectedIds.contains(dish.id),
                loading: _loadingDetailIds.contains(dish.id),
                onTap: () => _toggleDish(dish),
              ),
            ),
        ],
      ),
    );
  }
}

class _IngredientCard extends StatelessWidget {
  const _IngredientCard({
    required this.need,
    required this.available,
    required this.ordering,
    required this.toggling,
    required this.onToggleAvailable,
    required this.onOrder,
  });

  final _IngredientNeed need;
  final bool available;
  final bool ordering;
  final bool toggling;
  final VoidCallback onToggleAvailable;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: available
                      ? context.colors.secondary.withValues(alpha: 0.16)
                      : context.nutri.warningContainer,
                  child: Icon(
                    available
                        ? Icons.check_rounded
                        : Icons.shopping_basket_outlined,
                    size: 18,
                    color: available
                        ? context.colors.secondary
                        : context.nutri.warning,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        need.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatGrams(need.amountG),
                        style: text.labelSmall?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: available
                      ? FilledButton.tonalIcon(
                          onPressed: toggling ? null : onToggleAvailable,
                          icon:
                              const Icon(Icons.check_circle_rounded, size: 17),
                          label: Text(l10n.haveItButton),
                        )
                      : OutlinedButton.icon(
                          onPressed: toggling ? null : onToggleAvailable,
                          icon: const Icon(
                            Icons.check_box_outline_blank_rounded,
                            size: 17,
                          ),
                          label: Text(l10n.haveItButton),
                        ),
                ),
                if (!available) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: ordering ? null : onOrder,
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 17,
                      ),
                      label: Text(l10n.orderIngredientButton),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DishPickCard extends StatelessWidget {
  const _DishPickCard({
    required this.dish,
    required this.selected,
    required this.loading,
    required this.onTap,
  });

  final DishSummary dish;
  final bool selected;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      color: selected
          ? context.colors.primaryContainer.withValues(alpha: 0.55)
          : context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected
              ? context.colors.primary
              : context.colors.outline.withValues(alpha: 0.5),
          width: selected ? 1.4 : 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              MealThumbnail(
                label: dish.nameUz,
                slug: dish.slug,
                imageUrl: dish.imageUrl,
                width: 58,
                height: 58,
                radius: 13,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dish.nameUz,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${dishCategoryLabel(l10n, dish.category)} · '
                      '${formatKcal(dish.defaultPortionKcal)} · '
                      '${formatGrams(dish.defaultPortionG)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(
                        color: context.nutri.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (loading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                )
              else
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                  color:
                      selected ? context.colors.primary : context.nutri.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
