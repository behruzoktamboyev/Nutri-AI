import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/utils/labels.dart';
import '../../diary/models/diary_models.dart';
import '../domain/ai_action.dart';

Future<AiAction?> showAiActionEditSheet(
  BuildContext context, {
  required AiAction action,
}) {
  return showModalBottomSheet<AiAction>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _AiActionEditSheet(action: action),
  );
}

class _AiActionEditSheet extends StatefulWidget {
  const _AiActionEditSheet({required this.action});

  final AiAction action;

  @override
  State<_AiActionEditSheet> createState() => _AiActionEditSheetState();
}

class _AiActionEditSheetState extends State<_AiActionEditSheet> {
  late MealSlot _slot;
  late List<TextEditingController> _controllers;
  late TextEditingController _waterController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _slot = widget.action.mealSlot ?? MealSlot.lunch;
    _controllers = widget.action.items
        .map(
          (item) => TextEditingController(
            text: item.weightG.round().toString(),
          ),
        )
        .toList();
    _waterController = TextEditingController(
      text: (widget.action.amountMl ?? 0).toString(),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    _waterController.dispose();
    super.dispose();
  }

  void _save() {
    if (widget.action.type == AiActionType.logWater) {
      final amount = int.tryParse(_waterController.text.trim());
      if (amount == null || amount < 1 || amount > 5000) {
        setState(() => _error = context.l10n.aiActionNoItems);
        return;
      }
      Navigator.of(context).pop(widget.action.copyWith(amountMl: amount));
      return;
    }
    final updated = <AiMealItem>[];
    for (var i = 0; i < widget.action.items.length; i++) {
      final item = widget.action.items[i];
      final grams = double.tryParse(
        _controllers[i].text.trim().replaceAll(',', '.'),
      );
      if (grams == null || grams < 1 || grams > 5000) {
        setState(() => _error = context.l10n.aiActionNoItems);
        return;
      }
      final ratio = item.weightG <= 0 ? 1.0 : grams / item.weightG;
      updated.add(
        item.copyWith(
          weightG: grams,
          kcal: item.kcal * ratio,
          proteinG: item.proteinG * ratio,
          fatG: item.fatG * ratio,
          carbsG: item.carbsG * ratio,
        ),
      );
    }
    Navigator.of(context).pop(
      widget.action.copyWith(mealSlot: _slot, items: updated),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final isWater = widget.action.type == AiActionType.logWater;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.aiActionEditTitle, style: text.titleMedium),
            const SizedBox(height: 12),
            if (isWater)
              TextField(
                controller: _waterController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.aiActionAmountMl,
                ),
              )
            else ...[
              DropdownButtonFormField<MealSlot>(
                initialValue: _slot,
                decoration: InputDecoration(labelText: l10n.aiActionMealSlot),
                items: MealSlot.values
                    .map(
                      (slot) => DropdownMenuItem(
                        value: slot,
                        child: Text(mealSlotLabel(l10n, slot)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _slot = value);
                },
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < widget.action.items.length; i++) ...[
                Text(
                  context.foodName(widget.action.items[i].titleLatin),
                  style: text.labelLarge,
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: _controllers[i],
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.aiActionAmountGrams,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
            if (_error != null) ...[
              Text(
                _error!,
                style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: _save,
              child: Text(l10n.aiActionSave),
            ),
          ],
        ),
      ),
    );
  }
}
