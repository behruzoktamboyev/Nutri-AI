import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/food_match.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../profile/presentation/paywall_sheet.dart';
import '../models/plan_models.dart';
import 'food_selection_screen.dart';

class GroceryListScreen extends StatefulWidget {
  const GroceryListScreen({super.key, required this.initialPlan});

  final MealPlan initialPlan;

  @override
  State<GroceryListScreen> createState() => _GroceryListScreenState();
}

class _GroceryListScreenState extends State<GroceryListScreen> {
  late MealPlan _plan;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _plan = widget.initialPlan;
  }

  Future<void> _toggle(GroceryItem item) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .toggleGrocery(plan: _plan, groceryName: item.nameUz);
      if (!mounted) return;
      setState(() => _plan = updated);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changeFamily(int next) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .setFamilySize(plan: _plan, familySize: next);
      if (!mounted) return;
      setState(() => _plan = updated);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<PlannedMealItem> _cookableMeals(Set<String> availableNames) {
    final result = <PlannedMealItem>[];
    final seen = <String>{};
    for (final day in _plan.days) {
      for (final item in day.items) {
        if (item.ingredients.isEmpty) continue;
        final canCook = item.ingredients.every(
          (ingredient) =>
              foodNameInCollection(ingredient.nameUz, availableNames),
        );
        if (!canCook) continue;
        if (seen.add(normalizeFoodName(item.nameUz))) {
          result.add(item);
        }
      }
    }
    return result;
  }

  Future<void> _showMakeMealSheet(
    List<PlannedMealItem> cookable,
  ) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final text = Theme.of(sheetContext).textTheme;
        return SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.makeMealTitle, style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      l10n.makeMealReadyCount(cookable.length),
                      style: text.labelMedium?.copyWith(
                        color: sheetContext.nutri.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: cookable.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.soup_kitchen_outlined,
                              size: 46,
                              color: sheetContext.nutri.muted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.makeMealEmpty,
                              textAlign: TextAlign.center,
                              style: text.bodyMedium,
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: cookable.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final meal = cookable[index];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  MealThumbnail(
                                    label: meal.nameUz,
                                    slug: null,
                                    width: 64,
                                    height: 64,
                                    radius: 14,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                meal.nameUz,
                                                style: text.titleSmall,
                                              ),
                                            ),
                                            Icon(
                                              Icons.check_circle_rounded,
                                              size: 18,
                                              color: context.colors.secondary,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${mealSlotLabel(l10n, meal.slot)} · '
                                          '${formatGrams(meal.weightG)} · '
                                          '${formatKcal(meal.kcal)}',
                                          style: text.labelSmall?.copyWith(
                                            color: context.nutri.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'O ${formatGrams(meal.proteinG)} · '
                                          'Y ${formatGrams(meal.fatG)} · '
                                          'U ${formatGrams(meal.carbsG)}',
                                          style: text.labelSmall,
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          meal.ingredients
                                              .map((e) =>
                                                  '${e.nameUz} ${formatGrams(e.amountG)}')
                                              .join(' · '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.labelSmall?.copyWith(
                                            color: context.nutri.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openFoodPicker() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => FoodSelectionScreen(initialPlan: _plan),
      ),
    );
    if (!mounted) return;
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .getActivePlan();
      if (!mounted) return;
      if (updated != null) setState(() => _plan = updated);
    } catch (_) {
      // Keeping the previous plan is fine; the picker already updated checked
      // items through the repository.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final premium = AppScope.of(context).session.isPremium;
    final items = _plan.groceries;
    final checked = items.where((item) => item.checked).length;
    final total = items.length;
    final progress = total == 0 ? 0.0 : checked / total;
    final family = _plan.familySize.clamp(1, 10);
    final availableNames =
        items.where((item) => item.checked).map((item) => item.nameUz).toSet();
    final cookable = _cookableMeals(availableNames);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.groceriesTitle)),
      bottomNavigationBar: premium && items.isNotEmpty && checked > 0
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: FilledButton.icon(
                onPressed: () => _showMakeMealSheet(cookable),
                icon: const Icon(Icons.soup_kitchen_outlined),
                label: Text(
                  '${l10n.makeMealButton} · ${cookable.length}',
                ),
              ),
            )
          : null,
      body: !premium
          ? AppEmptyState(
              icon: Icons.lock_outline_rounded,
              title: l10n.planLocked,
              actionLabel: l10n.planPremiumCta,
              onAction: () =>
                  showPaywallSheet(context, reason: l10n.planLocked),
            )
          : items.isEmpty
              ? AppEmptyState(
                  icon: Icons.shopping_basket_outlined,
                  title: l10n.groceryEmpty,
                )
              : RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 58,
                                height: 58,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox.expand(
                                      child: CircularProgressIndicator(
                                        value: 1,
                                        strokeWidth: 6,
                                        color: context.colors.surfaceVariant,
                                      ),
                                    ),
                                    SizedBox.expand(
                                      child: CircularProgressIndicator(
                                        value: progress,
                                        strokeWidth: 6,
                                        strokeCap: StrokeCap.round,
                                        color: context.colors.primary,
                                        backgroundColor: Colors.transparent,
                                      ),
                                    ),
                                    Text(
                                      '$checked/$total',
                                      style: text.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.groceriesTitle,
                                      style: text.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.groceriesProgress(checked, total),
                                      style: text.labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton.filledTonal(
                                tooltip: l10n.remove,
                                visualDensity: VisualDensity.compact,
                                onPressed: _busy || family <= 1
                                    ? null
                                    : () => _changeFamily(family - 1),
                                icon:
                                    const Icon(Icons.remove_rounded, size: 18),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Text(
                                  l10n.familyMultiplier(family),
                                  style: text.labelMedium,
                                ),
                              ),
                              IconButton.filledTonal(
                                tooltip: l10n.add,
                                visualDensity: VisualDensity.compact,
                                onPressed: _busy || family >= 10
                                    ? null
                                    : () => _changeFamily(family + 1),
                                icon: const Icon(Icons.add_rounded, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _openFoodPicker,
                          icon: const Icon(Icons.restaurant_menu_rounded),
                          label: Text(l10n.pickFoodsTitle),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: 128,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final scaled = item.amountG * family;
                          final amount = item.unit == 'ml'
                              ? formatGroceryMl(scaled)
                              : formatGroceryAmount(scaled);
                          return _GroceryBlockCard(
                            item: item,
                            amount: amount,
                            busy: _busy,
                            onTap: () => _toggle(item),
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _GroceryBlockCard extends StatelessWidget {
  const _GroceryBlockCard({
    required this.item,
    required this.amount,
    required this.busy,
    required this.onTap,
  });

  final GroceryItem item;
  final String amount;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final checked = item.checked;
    return Card(
      color: checked
          ? context.colors.surfaceContainerHighest
          : context.colors.surface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  MealThumbnail(
                    label: item.nameUz,
                    imageUrl: item.imageUrl,
                    width: 42,
                    height: 42,
                    radius: 11,
                    icon: Icons.shopping_basket_outlined,
                  ),
                  const Spacer(),
                  Icon(
                    checked
                        ? Icons.check_circle_rounded
                        : Icons.check_box_outline_blank_rounded,
                    color: checked
                        ? context.colors.secondary
                        : context.nutri.muted,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                item.nameUz,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.labelLarge?.copyWith(
                  height: 1.15,
                  decoration: checked ? TextDecoration.lineThrough : null,
                  color:
                      checked ? context.nutri.muted : context.colors.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                amount,
                style: text.labelSmall?.copyWith(
                  color: checked ? context.nutri.muted : context.colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
