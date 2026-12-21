import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../ingredients/domain/ingredient_image_resolver.dart';

class IngredientImage extends StatelessWidget {
  const IngredientImage({
    super.key,
    required this.ingredient,
    this.cacheWidth,
    this.cacheHeight,
    this.radius = 12,
  });

  final Ingredient ingredient;
  final int? cacheWidth;
  final int? cacheHeight;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final assetPath = IngredientImageResolver.resolveBundledAsset(ingredient);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: assetPath == null
          ? _placeholder(context)
          : Image.asset(
              assetPath,
              fit: BoxFit.cover,
              cacheWidth: cacheWidth,
              cacheHeight: cacheHeight,
              filterQuality: FilterQuality.low,
              errorBuilder: (_, __, ___) => _placeholder(context),
            ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.nutri.accentContainer,
            colors.primaryContainer,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        _iconFor(ingredient.category),
        color: colors.primary,
        size: 30,
      ),
    );
  }

  static IconData _iconFor(IngredientCategory category) {
    return switch (category) {
      IngredientCategory.meatFish => Icons.set_meal_rounded,
      IngredientCategory.eggsDairy => Icons.egg_outlined,
      IngredientCategory.grains => Icons.rice_bowl_outlined,
      IngredientCategory.legumes => Icons.grain_rounded,
      IngredientCategory.vegetables => Icons.eco_outlined,
      IngredientCategory.greens => Icons.grass_rounded,
      IngredientCategory.fruits => Icons.apple_rounded,
      IngredientCategory.oilsFats => Icons.opacity_rounded,
      IngredientCategory.nuts => Icons.nature_rounded,
      IngredientCategory.beverages => Icons.local_cafe_outlined,
      IngredientCategory.spicesSweets => Icons.cookie_outlined,
      IngredientCategory.other => Icons.shopping_basket_outlined,
    };
  }
}
