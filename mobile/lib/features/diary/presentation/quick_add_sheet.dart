import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../dishes/models/dish_models.dart';
import '../models/diary_models.dart';

Future<FoodLogEntry?> showQuickAddSheet(
  BuildContext context, {
  MealSlot? initialSlot,
  DateTime? date,
  bool manualOnly = false,
}) {
  return showModalBottomSheet<FoodLogEntry?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => QuickAddSheet(
      initialSlot: initialSlot,
      date: date,
      manualOnly: manualOnly,
    ),
  );
}

MealSlot defaultSlotForNow() {
  final hour = DateTime.now().hour;
  if (hour < 11) return MealSlot.breakfast;
  if (hour < 16) return MealSlot.lunch;
  if (hour < 21) return MealSlot.dinner;
  return MealSlot.snack;
}

class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({
    super.key,
    this.initialSlot,
    this.date,
    this.manualOnly = false,
  });

  final MealSlot? initialSlot;
  final DateTime? date;
  final bool manualOnly;

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  final _searchController = TextEditingController();
  final _nameController = TextEditingController();
  final _weightController = TextEditingController(text: '100');
  final _kcalController = TextEditingController();
  final _proteinController = TextEditingController();
  final _fatController = TextEditingController();
  final _carbsController = TextEditingController();
  Timer? _debounce;

  late MealSlot _slot;
  late int _tab;
  List<DishSummary> _dishes = const [];
  List<RecentFood> _recent = const [];
  bool _loading = false;
  String? _error;
  String? _formError;
  DishSummary? _selectedDish;
  double _grams = 250;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _slot = widget.initialSlot ?? defaultSlotForNow();
    _tab = widget.manualOnly ? 1 : 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRecent();
      _searchDishes();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _nameController.dispose();
    _weightController.dispose();
    _kcalController.dispose();
    _proteinController.dispose();
    _fatController.dispose();
    _carbsController.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    try {
      final items = await AppScope.read(context)
          .dependencies
          .diaryRepository
          .getRecentFoods();
      if (!mounted) return;
      setState(() => _recent = items);
    } catch (_) {
      // Recents are a convenience; failures are non-fatal.
    }
  }

  Future<void> _searchDishes() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await AppScope.read(context)
          .dependencies
          .dishRepository
          .searchDishes(
            query: _searchController.text.trim().isEmpty
                ? null
                : _searchController.text.trim(),
            limit: 30,
          );
      if (!mounted) return;
      setState(() {
        _dishes = result.items;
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

  void _selectDish(DishSummary dish) {
    setState(() {
      _selectedDish = dish;
      _grams = dish.defaultPortionG.toDouble();
      _error = null;
    });
  }

  void _selectRecent(RecentFood food) {
    setState(() {
      _selectedDish = null;
      _nameController.text = food.nameUz;
      _weightController.text = food.weightG.round().toString();
      _kcalController.text = food.kcal.round().toString();
      _proteinController.text = formatDecimalTrimmed(food.proteinG);
      _fatController.text = formatDecimalTrimmed(food.fatG);
      _carbsController.text = formatDecimalTrimmed(food.carbsG);
      _tab = 1;
      _formError = null;
    });
  }

  Future<void> _saveManual() async {
    final l10n = context.l10n;
    final name = _nameController.text.trim();
    final weight = double.tryParse(_weightController.text.trim());
    final kcal = double.tryParse(_kcalController.text.trim());
    final protein = double.tryParse(
      _proteinController.text.trim().replaceAll(',', '.'),
    );
    final fat = double.tryParse(
      _fatController.text.trim().replaceAll(',', '.'),
    );
    final carbs = double.tryParse(
      _carbsController.text.trim().replaceAll(',', '.'),
    );
    if (name.isEmpty ||
        weight == null ||
        weight <= 0 ||
        kcal == null ||
        kcal < 0) {
      setState(() => _formError = l10n.mandatoryFieldsError);
      return;
    }
    await _persist(
      nameUz: name,
      weightG: weight,
      kcal: kcal,
      proteinG: protein ?? 0,
      fatG: fat ?? 0,
      carbsG: carbs ?? 0,
    );
  }

  Future<void> _saveDish() async {
    final dish = _selectedDish;
    if (dish == null) return;
    await _persist(
      nameUz: dish.nameUz,
      weightG: _grams,
      kcal: dish.kcalForGrams(_grams),
      proteinG: dish.proteinForGrams(_grams),
      fatG: dish.fatForGrams(_grams),
      carbsG: dish.carbsForGrams(_grams),
      dishId: dish.id,
    );
  }

  Future<void> _persist({
    required String nameUz,
    required double weightG,
    required double kcal,
    required double proteinG,
    required double fatG,
    required double carbsG,
    int? dishId,
  }) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      final entry = await AppScope.read(context).dependencies.diaryRepository.addEntry(
            nameUz: nameUz,
            slot: _slot,
            weightG: weightG,
            kcal: kcal,
            proteinG: proteinG,
            fatG: fatG,
            carbsG: carbsG,
            dishId: dishId,
            date: widget.date,
          );
      if (!mounted) return;
      Navigator.of(context).pop(entry);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _formError = apiErrorMessage(context, error);
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.9,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l10n.quickAddTitle, style: text.titleMedium),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<int>(
                segments: [
                  ButtonSegment(
                    value: 0,
                    icon: const Icon(Icons.restaurant_menu_rounded),
                    label: Text(l10n.quickAddDishTab),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: const Icon(Icons.edit_note_rounded),
                    label: Text(l10n.quickAddManualTab),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (value) =>
                    setState(() => _tab = value.first),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l10n.chooseSlot, style: text.labelLarge),
                    ...MealSlot.values.map(
                      (slot) => ChoiceChip(
                        label: Text(mealSlotLabel(l10n, slot)),
                        selected: _slot == slot,
                        onSelected: (_) => setState(() => _slot = slot),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (_formError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: InlineErrorBanner(message: _formError!),
              ),
            Expanded(
              child: _tab == 0 ? _buildDishTab(context) : _buildManualTab(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDishTab(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final selected = _selectedDish;
    if (selected != null) {
      final kcal = selected.kcalForGrams(_grams);
      final base = selected.defaultPortionG.toDouble();
      final maxGrams = (base * 3).clamp(300, 900).toDouble();
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: l10n.back,
                onPressed: () => setState(() => _selectedDish = null),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Text(
                  context.foodName(
                    selected.nameUz,
                    slug: selected.slug,
                    nameRu: selected.nameRu,
                    nameEn: selected.nameEn,
                  ),
                  style: text.titleMedium,
                ),
              ),
              if (selected.verifiedByDietitian)
                Icon(
                  Icons.verified_rounded,
                  color: context.colors.primary,
                  size: 18,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: MealThumbnail(
              label: context.foodName(
                selected.nameUz,
                slug: selected.slug,
                nameRu: selected.nameRu,
                nameEn: selected.nameEn,
              ),
              slug: selected.slug,
              imageUrl: selected.imageUrl,
              width: 150,
              height: 130,
              radius: 20,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(l10n.weightGrams, style: text.labelMedium),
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
                    value: _grams.clamp(20, maxGrams).toDouble(),
                    min: 20,
                    max: maxGrams,
                    divisions: ((maxGrams - 20) / 5).round(),
                    label: context.nutrition.grams(_grams),
                    onChanged: (value) => setState(
                      () => _grams = (value / 5).round() * 5.0,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(
                            () => _grams = (base * 0.5).roundToDouble(),
                          ),
                          child: Text(l10n.presetHalf),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              setState(() => _grams = base.roundToDouble()),
                          child: Text(l10n.presetOne),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(
                            () => _grams = (base * 1.5).roundToDouble(),
                          ),
                          child: Text(l10n.presetOneHalf),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        context.nutrition.kcal(kcal),
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _EmphasizedMacroPill(
                          label: l10n.protein,
                          value: context.nutrition.grams(
                            selected.proteinForGrams(_grams),
                          ),
                          background: context.colors.primaryContainer,
                          foreground: context.colors.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _EmphasizedMacroPill(
                          label: l10n.fat,
                          value: context.nutrition.grams(
                            selected.fatForGrams(_grams),
                          ),
                          background: context.nutri.warningContainer,
                          foreground: context.nutri.fat,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _EmphasizedMacroPill(
                          label: l10n.carbs,
                          value: context.nutrition.grams(
                            selected.carbsForGrams(_grams),
                          ),
                          background: context.nutri.accentContainer,
                          foreground: context.colors.secondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _saveDish,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_rounded),
            label: Text(l10n.addToDiary),
          ),
        ],
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 280), _searchDishes);
            },
            onSubmitted: (_) => _searchDishes(),
            decoration: InputDecoration(
              hintText: l10n.searchDishHint,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
        ),
        if (_recent.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(
                    child: Text(l10n.recent, style: text.labelMedium),
                  ),
                ),
                ..._recent.map(
                  (food) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: const Icon(Icons.history_rounded, size: 16),
                      label: Text(
                        '${context.foodName(food.nameUz)} · '
                        '${context.nutrition.grams(food.weightG)}',
                      ),
                      onPressed: () => _selectRecent(food),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: _loading
              ? const CardSkeletonList(count: 4)
              : _error != null
                  ? AppErrorView(message: _error!, onRetry: _searchDishes)
                  : _dishes.isEmpty
                      ? AppEmptyState(
                          icon: Icons.search_off_rounded,
                          title: l10n.noDishes,
                          message: l10n.searchNoResults,
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            mainAxisExtent: 194,
                          ),
                          itemCount: _dishes.length,
                          itemBuilder: (context, index) {
                            final dish = _dishes[index];
                            return _DishBlockCard(
                              dish: dish,
                              onTap: () => _selectDish(dish),
                            );
                          },
                        ),
        ),
      ],
    );
  }

  Widget _buildManualTab(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        TextField(
          controller: _nameController,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.entryName,
            prefixIcon: const Icon(Icons.edit_outlined),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _kcalController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: l10n.entryKcal),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _weightController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: l10n.portionWeight),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _proteinController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.entryProtein),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _fatController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.entryFat),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _carbsController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.entryCarbs),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _saving ? null : _saveManual,
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_rounded),
          label: Text(l10n.addToDiary),
        ),
      ],
    );
  }
}

class _DishBlockCard extends StatelessWidget {
  const _DishBlockCard({required this.dish, required this.onTap});

  final DishSummary dish;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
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
                    width: 200,
                    height: 100,
                    radius: 0,
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: context.colors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 17,
                        color: context.colors.onPrimary,
                      ),
                    ),
                  ),
                  if (dish.verifiedByDietitian)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: context.colors.primary,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.foodName(
                      dish.nameUz,
                      slug: dish.slug,
                      nameRu: dish.nameRu,
                      nameEn: dish.nameEn,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${context.nutrition.grams(dish.defaultPortionG)} · '
                    '${context.nutrition.kcal(dish.defaultPortionKcal)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: context.colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${context.l10n.protein}: ${context.nutrition.grams(dish.proteinForGrams(dish.defaultPortionG.toDouble()))}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: context.colors.onPrimaryContainer,
                      ),
                    ),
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

class _EmphasizedMacroPill extends StatelessWidget {
  const _EmphasizedMacroPill({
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
