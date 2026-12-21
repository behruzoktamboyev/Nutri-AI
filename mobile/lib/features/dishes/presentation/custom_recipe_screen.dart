import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../data/dish_repository.dart';
import '../models/dish_models.dart';

class _RecipeLine {
  const _RecipeLine({required this.ingredient, required this.grams});

  final IngredientSummary ingredient;
  final double grams;
}

class _PickedIngredient {
  const _PickedIngredient({required this.ingredient, required this.grams});

  final IngredientSummary ingredient;
  final double grams;
}

class CustomRecipeScreen extends StatefulWidget {
  const CustomRecipeScreen({super.key});

  @override
  State<CustomRecipeScreen> createState() => _CustomRecipeScreenState();
}

class _CustomRecipeScreenState extends State<CustomRecipeScreen> {
  final _nameController = TextEditingController();
  final List<TextEditingController> _stepControllers = [
    TextEditingController(),
  ];
  final List<_RecipeLine> _lines = [];
  int _servings = 2;
  String _portionUnit = 'porsiya';
  RecipeNutritionSummary? _preview;
  bool _previewLoading = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    for (final controller in _stepControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _recalculate() async {
    if (_lines.isEmpty) {
      setState(() {
        _preview = null;
        _previewLoading = false;
      });
      return;
    }
    setState(() => _previewLoading = true);
    try {
      final summary = await AppScope.read(context)
          .dependencies
          .dishRepository
          .previewRecipeNutrition(
            ingredients: _lines
                .map(
                  (line) => RecipeIngredientInput(
                    ingredientId: line.ingredient.id,
                    weightG: line.grams,
                  ),
                )
                .toList(),
            servingsCount: _servings,
          );
      if (!mounted) return;
      setState(() {
        _preview = summary;
        _previewLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _previewLoading = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  Future<double?> _askGrams(double initial) async {
    final l10n = context.l10n;
    final controller = TextEditingController(
      text: initial.round().toString(),
    );
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        String? error;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(l10n.ingredientWeight),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null) ...[
                    InlineErrorBanner(message: error!),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(suffixText: 'g'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final value = double.tryParse(controller.text.trim());
                    if (value == null || value <= 0 || value > 5000) {
                      setDialogState(() => error = l10n.invalidNumber);
                      return;
                    }
                    Navigator.of(dialogContext).pop(value);
                  },
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
    return result;
  }

  Future<void> _addIngredient() async {
    final repo = AppScope.read(context).dependencies.dishRepository;
    final picked = await showModalBottomSheet<_PickedIngredient>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _IngredientPickerSheet(repository: repo),
    );
    if (picked == null || !mounted) return;
    final grams = await _askGrams(picked.grams);
    if (grams == null || !mounted) return;
    setState(() {
      _lines.add(_RecipeLine(ingredient: picked.ingredient, grams: grams));
      _error = null;
    });
    await _recalculate();
  }

  Future<void> _editLine(int index) async {
    final grams = await _askGrams(_lines[index].grams);
    if (grams == null || !mounted) return;
    setState(() {
      _lines[index] = _RecipeLine(
        ingredient: _lines[index].ingredient,
        grams: grams,
      );
    });
    await _recalculate();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    if (_nameController.text.trim().isEmpty || _lines.isEmpty) {
      setState(() => _error = l10n.mandatoryFieldsError);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await AppScope.read(context)
          .dependencies
          .dishRepository
          .createCustomRecipe(
            nameUz: _nameController.text.trim(),
            portionUnit: _portionUnit,
            servingsCount: _servings,
            ingredients: _lines
                .map(
                  (line) => RecipeIngredientInput(
                    ingredientId: line.ingredient.id,
                    weightG: line.grams,
                  ),
                )
                .toList(),
            recipeStepsUz: _stepControllers
                .map((controller) => controller.text.trim())
                .where((text) => text.isNotEmpty)
                .toList(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final preview = _preview;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.createRecipe)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            if (_error != null) ...[
              InlineErrorBanner(message: _error!),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.recipeName,
                prefixIcon: const Icon(Icons.restaurant_menu_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _portionUnit,
                    decoration: InputDecoration(labelText: l10n.unitLabel),
                    items: [
                      DropdownMenuItem(
                          value: 'porsiya', child: Text(l10n.portion)),
                      DropdownMenuItem(value: 'kosa', child: Text(l10n.bowl)),
                      DropdownMenuItem(value: 'dona', child: Text(l10n.piece)),
                      DropdownMenuItem(value: 'bolak', child: Text(l10n.slice)),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _portionUnit = value);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(l10n.servings, style: text.labelMedium),
                      ),
                      IconButton(
                        tooltip: l10n.remove,
                        onPressed: _servings > 1
                            ? () {
                                setState(() => _servings--);
                                _recalculate();
                              }
                            : null,
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                      ),
                      Text('$_servings', style: text.titleSmall),
                      IconButton(
                        tooltip: l10n.add,
                        onPressed: _servings < 12
                            ? () {
                                setState(() => _servings++);
                                _recalculate();
                              }
                            : null,
                        icon: const Icon(Icons.add_circle_outline_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(
              title: l10n.recipeIngredients,
              actionLabel: l10n.addIngredient,
              onAction: _addIngredient,
            ),
            if (_lines.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.noIngredientsYet,
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  ),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < _lines.length; i++) ...[
                      ListTile(
                        dense: true,
                        title: Text(
                          context.foodName(
                            _lines[i].ingredient.nameUz,
                            nameRu: _lines[i].ingredient.nameRu,
                            nameEn: _lines[i].ingredient.nameEn,
                          ),
                        ),
                        subtitle: Text(
                          context.nutrition.grams(_lines[i].grams),
                        ),
                        trailing: IconButton(
                          tooltip: l10n.remove,
                          onPressed: () {
                            setState(() => _lines.removeAt(i));
                            _recalculate();
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                        onTap: () => _editLine(i),
                      ),
                      if (i != _lines.length - 1) const Divider(),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 20),
            SectionHeader(title: l10n.recipePreview),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: _previewLoading
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : preview == null
                        ? Text(
                            l10n.noIngredientsYet,
                            style: text.bodySmall,
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      l10n.perServing,
                                      style: text.titleSmall,
                                    ),
                                  ),
                                  Text(
                                    formatKcal(preview.perServingKcal),
                                    style: text.titleSmall?.copyWith(
                                      color: context.colors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${formatGrams(preview.perServingWeightG)} · '
                                '${l10n.protein} ${formatGrams(preview.perServingProteinG)} · '
                                '${l10n.fat} ${formatGrams(preview.perServingFatG)} · '
                                '${l10n.carbs} ${formatGrams(preview.perServingCarbsG)}',
                                style: text.bodySmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${l10n.nutritionPer100g}: '
                                '${formatKcal(preview.kcalPer100g)} · '
                                '${l10n.protein} ${formatGrams(preview.proteinGPer100g)} · '
                                '${l10n.fat} ${formatGrams(preview.fatGPer100g)} · '
                                '${l10n.carbs} ${formatGrams(preview.carbsGPer100g)}',
                                style: text.bodySmall,
                              ),
                            ],
                          ),
              ),
            ),
            const SizedBox(height: 20),
            SectionHeader(
              title: l10n.stepsTitle,
              actionLabel: l10n.addStep,
              onAction: () {
                setState(() => _stepControllers.add(TextEditingController()));
              },
            ),
            for (var i = 0; i < _stepControllers.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 14, right: 8),
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: context.colors.primaryContainer,
                        child: Text(
                          '${i + 1}',
                          style: text.labelMedium?.copyWith(
                            color: context.colors.primary,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _stepControllers[i],
                        maxLines: 2,
                        minLines: 1,
                        decoration: InputDecoration(hintText: l10n.stepHint),
                      ),
                    ),
                    if (_stepControllers.length > 1)
                      IconButton(
                        tooltip: l10n.remove,
                        onPressed: () {
                          setState(() {
                            _stepControllers.removeAt(i).dispose();
                          });
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.saveRecipe),
            ),
          ],
        ),
      ),
    );
  }
}

class _IngredientPickerSheet extends StatefulWidget {
  const _IngredientPickerSheet({required this.repository});

  final DishRepository repository;

  @override
  State<_IngredientPickerSheet> createState() => _IngredientPickerSheetState();
}

class _IngredientPickerSheetState extends State<_IngredientPickerSheet> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<IngredientSummary> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.repository.listIngredients(
        query: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        limit: 80,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 250),
                    _load,
                  );
                },
                decoration: InputDecoration(
                  hintText: l10n.searchIngredients,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? AppErrorView(message: _error!, onRetry: _load)
                      : _items.isEmpty
                          ? AppEmptyState(
                              icon: Icons.search_off_rounded,
                              title: l10n.searchNoResults,
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) => const Divider(),
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                return ListTile(
                                  title: Text(
                                    context.foodName(
                                      item.nameUz,
                                      nameRu: item.nameRu,
                                      nameEn: item.nameEn,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${l10n.nutritionPer100g}: '
                                    '${context.nutrition.macrosLine(
                                      protein: item.proteinPer100g,
                                      fat: item.fatPer100g,
                                      carbs: item.carbsPer100g,
                                    )}',
                                    style: text.bodySmall,
                                  ),
                                  trailing: const Icon(
                                    Icons.add_circle_outline_rounded,
                                  ),
                                  onTap: () => Navigator.of(context).pop(
                                    _PickedIngredient(
                                      ingredient: item,
                                      grams: 100,
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
