import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../domain/diet_table_catalog.dart';
import 'diet_table_detail_screen.dart';
import 'diet_table_widgets.dart';

class DietTablesScreen extends StatelessWidget {
  const DietTablesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final profile = AppScope.of(context).session.profile;
    final catalog = buildDietTableCatalog(l10n);
    final recommended = recommendedDietTableForProfile(profile);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dietTableTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(l10n.dietTableSubtitle, style: text.titleSmall),
          const SizedBox(height: 4),
          Text(
            l10n.dietTablePreviewSubtitle,
            style: text.bodySmall?.copyWith(color: context.nutri.muted),
          ),
          const SizedBox(height: 12),
          Card(
            color: context.colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.dietTableBasedOn, style: text.titleSmall),
                        const SizedBox(height: 2),
                        Text(l10n.dietTableDisclaimer, style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ...catalog.map(
            (table) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DietTableBlockCard(
                table: table,
                recommended: table.number == recommended,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => DietTableDetailScreen(
                      table: table,
                      recommended: table.number == recommended,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
