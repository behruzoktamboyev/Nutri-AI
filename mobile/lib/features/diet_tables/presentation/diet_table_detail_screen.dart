import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/diet_table.dart';
import 'diet_table_widgets.dart';

class DietTableDetailScreen extends StatelessWidget {
  const DietTableDetailScreen({
    super.key,
    required this.table,
    required this.recommended,
  });

  final DietTable table;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dietTableTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            color: context.colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.primary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          table.code,
                          style: text.titleLarge?.copyWith(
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
                            if (recommended) ...[
                              AppPill(
                                label: l10n.dietTableAssignedToYou,
                                background: context.colors.primary,
                                foreground: context.colors.onPrimary,
                                icon: Icons.verified_rounded,
                              ),
                              const SizedBox(height: 6),
                            ],
                            Text(
                              l10n.dietTableNumber(table.number),
                              style: text.labelMedium?.copyWith(
                                color: context.colors.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(table.title, style: text.titleMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    table.description,
                    style: text.bodyMedium?.copyWith(
                      color: context.colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          DietTableInfoBlock(
            icon: Icons.medical_information_outlined,
            title: l10n.dietTableIndications,
            body: table.indications,
          ),
          const SizedBox(height: 10),
          DietTableInfoBlock(
            icon: Icons.check_circle_outline_rounded,
            title: l10n.dietTableAllowed,
            body: table.allowed,
            background: context.nutri.accentContainer,
          ),
          const SizedBox(height: 10),
          DietTableInfoBlock(
            icon: Icons.block_rounded,
            title: l10n.dietTableAvoid,
            body: table.avoid,
            background: context.nutri.warningContainer,
          ),
          const SizedBox(height: 10),
          DietTableInfoBlock(
            icon: Icons.restaurant_menu_rounded,
            title: l10n.dietTableSampleMenu,
            body: table.sampleMenu,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.dietTableDisclaimer,
            style: text.bodySmall?.copyWith(color: context.nutri.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
