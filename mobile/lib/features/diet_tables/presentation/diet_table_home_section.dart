import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../profile/models/profile_models.dart';
import '../domain/diet_table_catalog.dart';
import 'diet_table_detail_screen.dart';
import 'diet_table_widgets.dart';
import 'diet_tables_screen.dart';

class DietTableHomeSection extends StatelessWidget {
  const DietTableHomeSection({
    super.key,
    required this.profile,
  });

  final UserProfile? profile;

  void _openAll(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const DietTablesScreen()),
    );
  }

  void _openDetail(BuildContext context, int number, int recommended) {
    final l10n = context.l10n;
    final catalog = buildDietTableCatalog(l10n);
    final table = catalog.firstWhere(
      (item) => item.number == number,
      orElse: () => catalog.first,
    );
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DietTableDetailScreen(
          table: table,
          recommended: number == recommended,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final catalog = buildDietTableCatalog(l10n);
    final recommended = recommendedDietTableForProfile(profile);
    final selected = catalog.firstWhere(
      (item) => item.number == recommended,
      orElse: () => catalog.first,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l10n.dietTableSectionTitle,
          actionLabel: l10n.viewAll,
          onAction: () => _openAll(context),
        ),
        Card(
          color: context.colors.primaryContainer,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openDetail(context, selected.number, recommended),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.primary,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(
                          selected.code,
                          style: text.titleMedium?.copyWith(
                            color: context.colors.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppPill(
                              label: l10n.dietTableAssignedToYou,
                              background: context.colors.primary,
                              foreground: context.colors.onPrimary,
                              icon: Icons.verified_rounded,
                            ),
                            const SizedBox(height: 6),
                            Text(selected.title, style: text.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              selected.description,
                              style: text.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.colors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.dietTableAllBlocks,
                          style: text.labelLarge,
                        ),
                      ),
                      Text(
                        l10n.dietTableOpen,
                        style: text.labelMedium?.copyWith(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: catalog.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final table = catalog[index];
              return DietTableMiniBlock(
                table: table,
                recommended: table.number == recommended,
                onTap: () =>
                    _openDetail(context, table.number, recommended),
              );
            },
          ),
        ),
      ],
    );
  }
}
