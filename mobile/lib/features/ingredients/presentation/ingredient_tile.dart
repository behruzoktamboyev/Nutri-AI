import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/scaling/app_scale_tokens.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/ingredient.dart';
import 'ingredient_image.dart';

class IngredientTile extends StatelessWidget {
  const IngredientTile({
    super.key,
    required this.ingredient,
    required this.selected,
    required this.onTap,
  });

  final Ingredient ingredient;
  final ValueNotifier<bool> selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: selected,
      builder: (context, isSelected, _) {
        final colors = context.colors;
        final sc = context.sc;
        final badgeSize = sc.s(22, min: 19, max: 27);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: isSelected
                ? colors.primaryContainer.withValues(alpha: 0.72)
                : colors.surface,
            borderRadius: BorderRadius.circular(sc.radius(16)),
            border: Border.all(
              color: isSelected
                  ? colors.primary
                  : colors.outline.withValues(alpha: 0.45),
              width: isSelected ? sc.stroke(2) : sc.stroke(1),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.all(sc.gap(5)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final dpr = MediaQuery.devicePixelRatioOf(context);
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              IngredientImage(
                                ingredient: ingredient,
                                cacheWidth:
                                    (constraints.maxWidth * dpr).round(),
                                cacheHeight:
                                    (constraints.maxHeight * dpr).round(),
                                radius: sc.radius(11),
                              ),
                              if (isSelected)
                                Positioned(
                                  top: sc.gap(4),
                                  right: sc.gap(4),
                                  child: Container(
                                    width: badgeSize,
                                    height: badgeSize,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: colors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: sc.s(13, min: 11, max: 16),
                                      color: colors.onPrimary,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    SizedBox(height: sc.gap(4)),
                    Text(
                      ingredient.name(context.languageCode),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: isSelected
                                ? colors.onPrimaryContainer
                                : colors.onSurface,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
