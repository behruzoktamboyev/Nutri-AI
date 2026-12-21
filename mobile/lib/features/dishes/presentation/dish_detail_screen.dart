import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diary/models/diary_models.dart';
import '../domain/cooking_manuals.dart';
import '../models/dish_models.dart';

class DishDetailScreen extends StatefulWidget {
  const DishDetailScreen({super.key, required this.dishId});

  final int dishId;

  @override
  State<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends State<DishDetailScreen> {
  DishDetail? _dish;
  bool _loading = true;
  String? _error;
  int _variantIndex = 0;
  double _grams = 250;
  bool _favorite = false;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await AppScope.read(context)
          .dependencies
          .dishRepository
          .getDish(widget.dishId);
      if (!mounted) return;
      setState(() {
        _dish = detail;
        _variantIndex = 0;
        _grams = detail.variants.isNotEmpty
            ? detail.variants.first.portionWeightG.toDouble()
            : detail.defaultPortionG.toDouble();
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

  DishVariant? get _variant {
    final dish = _dish;
    if (dish == null || dish.variants.isEmpty) return null;
    final index = _variantIndex.clamp(0, dish.variants.length - 1);
    return dish.variants[index];
  }

  double _basePortionGrams() {
    final variant = _variant;
    final dish = _dish!;
    return (variant?.portionWeightG ?? dish.defaultPortionG).toDouble();
  }

  double get _kcalPer100g => _variant?.kcalPer100g ?? _dish!.kcalPer100g;
  double get _proteinPer100g =>
      _variant?.proteinGPer100g ?? _dish!.proteinGPer100g;
  double get _fatPer100g => _variant?.fatGPer100g ?? _dish!.fatGPer100g;
  double get _carbsPer100g => _variant?.carbsGPer100g ?? _dish!.carbsGPer100g;

  Future<void> _addToDiary() async {
    final dish = _dish;
    if (dish == null || _adding) return;
    final l10n = context.l10n;
    final slot = await showModalBottomSheet<MealSlot>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    l10n.chooseSlot,
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                ),
                ...MealSlot.values.map(
                  (item) => ListTile(
                    leading: Icon(
                      _slotIcon(item),
                      color: sheetContext.colors.primary,
                    ),
                    title: Text(mealSlotLabel(l10n, item)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(sheetContext).pop(item),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (slot == null || !mounted) return;
    setState(() => _adding = true);
    try {
      final variant = _variant;
      await AppScope.read(context).dependencies.diaryRepository.addEntry(
            nameUz: variant == null
                ? dish.nameUz
                : '${dish.nameUz} (${variant.nameUz})',
            slot: slot,
            weightG: _grams,
            kcal: _kcalPer100g * _grams / 100,
            proteinG: _proteinPer100g * _grams / 100,
            fatG: _fatPer100g * _grams / 100,
            carbsG: _carbsPer100g * _grams / 100,
            dishId: dish.id,
          );
      if (!mounted) return;
      showAppSnackBar(context, l10n.entrySaved);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  IconData _slotIcon(MealSlot slot) {
    return switch (slot) {
      MealSlot.breakfast => Icons.free_breakfast_outlined,
      MealSlot.lunch => Icons.lunch_dining_outlined,
      MealSlot.dinner => Icons.dinner_dining_outlined,
      MealSlot.snack => Icons.cookie_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dish = _dish;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          dish == null
              ? l10n.dishesTitle
              : context.foodName(
                  dish.nameUz,
                  slug: dish.slug,
                  nameRu: dish.nameRu,
                  nameEn: dish.nameEn,
                ),
        ),
        actions: [
          if (dish != null)
            IconButton(
              tooltip: _favorite ? l10n.removeFavorite : l10n.favoriteAdded,
              onPressed: () {
                setState(() => _favorite = !_favorite);
                showAppSnackBar(
                  context,
                  _favorite ? l10n.favoriteAdded : l10n.removeFavorite,
                );
              },
              icon: Icon(
                _favorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: _favorite ? context.colors.error : null,
              ),
            ),
        ],
      ),
      body: _loading
          ? const _DetailSkeleton()
          : _error != null
              ? AppErrorView(message: _error!, onRetry: _load)
              : dish == null
                  ? AppEmptyState(
                      icon: Icons.search_off_rounded,
                      title: l10n.dishNotFound,
                    )
                  : _buildContent(context, dish),
      bottomNavigationBar: dish == null || _loading || _error != null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _adding ? null : _addToDiary,
                        icon: _adding
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.add_rounded),
                        label: Text(l10n.addToDiary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildContent(BuildContext context, DishDetail dish) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final variant = _variant;
    final baseGrams = _basePortionGrams();
    final maxGrams = (baseGrams * 2.5).clamp(300, 1200).toDouble();
    final kcal = _kcalPer100g * _grams / 100;
    final protein = _proteinPer100g * _grams / 100;
    final fat = _fatPer100g * _grams / 100;
    final carbs = _carbsPer100g * _grams / 100;
    final price = variant?.estimatedPriceUzs ?? dish.estimatedCostUzs;
    final cookingSteps = CookingManuals.resolve(
      slug: dish.slug,
      name: dish.nameUz,
      existingSteps: dish.recipeStepsUz,
      category: dish.category,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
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
          width: double.infinity,
          height: 200,
          radius: 20,
          icon: Icons.restaurant_rounded,
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                context.foodName(
                  dish.nameUz,
                  slug: dish.slug,
                  nameRu: dish.nameRu,
                  nameEn: dish.nameEn,
                ),
                style: text.headlineSmall,
              ),
            ),
            if (dish.verifiedByDietitian)
              AppPill(
                label: l10n.verified,
                background: context.nutri.accentContainer,
                foreground: context.colors.secondary,
                icon: Icons.verified_rounded,
              ),
          ],
        ),
        if (dish.synonyms.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            dish.synonyms.join(', '),
            style: text.bodySmall,
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppPill(
              label: formatUzs(price),
              background: context.colors.surfaceContainerHighest,
              foreground: context.colors.onSurface,
              icon: Icons.payments_outlined,
            ),
            if (dish.prepTimeMin > 0)
              AppPill(
                label: '${dish.prepTimeMin} daq',
                background: context.nutri.infoContainer,
                foreground: context.nutri.info,
                icon: Icons.schedule_rounded,
              ),
            AppPill(
              label: dishCategoryLabel(l10n, dish.category),
              background: context.nutri.accentContainer,
              foreground: context.colors.secondary,
            ),
          ],
        ),
        if (dish.descriptionUz.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(dish.descriptionUz, style: text.bodyMedium),
        ],
        if (dish.variants.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l10n.variantsTitle, style: text.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: List.generate(dish.variants.length, (index) {
              final item = dish.variants[index];
              return ButtonSegment<int>(
                value: index,
                label: Text(
                  item.contextType == 'restaurant'
                      ? l10n.restaurantVariant
                      : l10n.homeVariant,
                ),
              );
            }),
            selected: {_variantIndex},
            onSelectionChanged: (value) {
              final index = value.first;
              setState(() {
                _variantIndex = index;
                _grams = dish.variants[index].portionWeightG.toDouble();
              });
            },
          ),
          if (variant != null) ...[
            const SizedBox(height: 6),
            Text(context.foodName(variant.nameUz), style: text.bodySmall),
          ],
        ],
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.portionWeight,
                        style: text.titleSmall,
                      ),
                    ),
                    Text(
                      context.nutrition.grams(_grams),
                      style: text.titleSmall?.copyWith(
                        color: context.colors.primary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _grams.clamp(30, maxGrams).toDouble(),
                  min: 30,
                  max: maxGrams,
                  divisions: ((maxGrams - 30) / 10).round(),
                  label: context.nutrition.grams(_grams),
                  onChanged: (value) =>
                      setState(() => _grams = (value / 10).round() * 10.0),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(
                          () => _grams = (baseGrams * 0.5).roundToDouble(),
                        ),
                        child: Text(l10n.presetHalf),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(
                          () => _grams = baseGrams.roundToDouble(),
                        ),
                        child: Text(l10n.presetOne),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(
                          () => _grams = (baseGrams * 1.5).roundToDouble(),
                        ),
                        child: Text(l10n.presetOneHalf),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.nutritionPerPortion, style: text.labelMedium),
                        Text(context.nutrition.kcal(kcal), style: text.headlineSmall),
                      ],
                    ),
                    Text(
                      context.nutrition.macrosLine(
                        protein: protein,
                        fat: fat,
                        carbs: carbs,
                      ),
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.nutritionPer100g, style: text.titleSmall),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                _MacroRow(
                  label: l10n.dailyKcal,
                  value: context.nutrition.kcal(_kcalPer100g),
                ),
                const Divider(),
                _MacroRow(
                  label: l10n.protein,
                  value: context.nutrition.grams(_proteinPer100g),
                ),
                const Divider(),
                _MacroRow(
                  label: l10n.fat,
                  value: context.nutrition.grams(_fatPer100g),
                ),
                const Divider(),
                _MacroRow(
                  label: l10n.carbs,
                  value: context.nutrition.grams(_carbsPer100g),
                ),
                const Divider(),
                _MacroRow(
                  label: l10n.fiber,
                  value: context.nutrition.grams(
                    variant?.fiberGPer100g ?? dish.fiberGPer100g,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.ingredientsTitle, style: text.titleSmall),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: dish.ingredients
                .map(
                  (ingredient) => ListTile(
                    dense: true,
                    leading: MealThumbnail(
                      label: context.foodName(ingredient.ingredientNameUz),
                      width: 36,
                      height: 36,
                      radius: 9,
                      icon: Icons.eco_outlined,
                    ),
                    title: Text(
                      context.foodName(ingredient.ingredientNameUz),
                      style: text.bodyMedium,
                    ),
                    trailing: Text(
                      context.nutrition.grams(ingredient.weightG),
                      style: text.bodySmall,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (cookingSteps.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l10n.stepsTitle, style: text.titleSmall),
          const SizedBox(height: 8),
          ...List.generate(cookingSteps.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: context.colors.primaryContainer,
                    child: Text(
                      '${index + 1}',
                      style: text.labelMedium?.copyWith(
                        color: context.colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(cookingSteps[index], style: text.bodyMedium),
                  ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 16),
        Text(l10n.allergensTitle, style: text.titleSmall),
        const SizedBox(height: 8),
        if (dish.allergens.isEmpty)
          Text(l10n.noAllergens, style: text.bodySmall)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: dish.allergens
                .map(
                  (item) => AppPill(
                    label: item,
                    background: context.nutri.warningContainer,
                    foreground: context.nutri.warning,
                    icon: Icons.warning_amber_rounded,
                  ),
                )
                .toList(),
          ),
      ],
    );
  }
}

class _MacroRow extends StatelessWidget {
  const _MacroRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyMedium)),
          Text(
            value,
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        AppSkeleton(height: 180, radius: 20),
        SizedBox(height: 16),
        AppSkeleton(width: 220, height: 24),
        SizedBox(height: 10),
        AppSkeleton(width: 140, height: 14),
        SizedBox(height: 20),
        AppSkeleton(height: 120, radius: 16),
        SizedBox(height: 16),
        AppSkeleton(height: 90, radius: 16),
        SizedBox(height: 16),
        AppSkeleton(height: 120, radius: 16),
      ],
    );
  }
}
