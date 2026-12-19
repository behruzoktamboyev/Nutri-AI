import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/dish_models.dart';
import 'custom_recipe_screen.dart';

class MyRecipesScreen extends StatefulWidget {
  const MyRecipesScreen({super.key});

  @override
  State<MyRecipesScreen> createState() => _MyRecipesScreenState();
}

class _MyRecipesScreenState extends State<MyRecipesScreen> {
  List<CustomRecipe> _items = const [];
  bool _loading = true;
  String? _error;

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
      final items = await AppScope.read(context)
          .dependencies
          .dishRepository
          .listCustomRecipes();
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

  Future<void> _create() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const CustomRecipeScreen()),
    );
    if (saved == true && mounted) {
      showAppSnackBar(context, context.l10n.recipeSaved);
      await _load();
    }
  }

  Future<void> _delete(CustomRecipe recipe) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteRecipeConfirm),
        content: Text(recipe.nameUz),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.read(context)
          .dependencies
          .dishRepository
          .archiveCustomRecipe(recipe.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myRecipesTitle),
        actions: [
          IconButton(
            tooltip: l10n.createRecipe,
            onPressed: _create,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: _loading
          ? const CardSkeletonList(count: 3)
          : _error != null
              ? AppErrorView(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? AppEmptyState(
                      icon: Icons.menu_book_outlined,
                      title: l10n.noRecipes,
                      actionLabel: l10n.createRecipe,
                      onAction: _create,
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final recipe = _items[index];
                          final text = Theme.of(context).textTheme;
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          recipe.nameUz,
                                          style: text.titleSmall,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: l10n.delete,
                                        onPressed: () => _delete(recipe),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${formatKcal(recipe.perServingKcal)} · '
                                    '${formatGrams(recipe.perServingWeightG)} · '
                                    'O ${formatGrams(recipe.perServingProteinG)} · '
                                    'Y ${formatGrams(recipe.perServingFatG)} · '
                                    'U ${formatGrams(recipe.perServingCarbsG)}',
                                    style: text.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${l10n.recipeIngredients}: '
                                    '${recipe.ingredients.map((e) => '${e.ingredientNameUz} ${formatGrams(e.weightG)}').join(', ')}',
                                    style: text.bodySmall?.copyWith(
                                      color: context.nutri.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
