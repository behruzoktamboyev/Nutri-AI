import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/profile_models.dart';

class TargetsEditScreen extends StatefulWidget {
  const TargetsEditScreen({super.key});

  @override
  State<TargetsEditScreen> createState() => _TargetsEditScreenState();
}

class _TargetsEditScreenState extends State<TargetsEditScreen> {
  late final TextEditingController _kcalController;
  late final TextEditingController _proteinController;
  late final TextEditingController _fatController;
  late final TextEditingController _carbsController;
  late final TextEditingController _waterController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = AppScope.read(context).session.profile;
    _kcalController = TextEditingController(
      text: '${profile?.manualTargetKcal ?? profile?.effectiveTargetKcal ?? 2000}',
    );
    _proteinController = TextEditingController(
      text: '${profile?.manualProteinG ?? profile?.effectiveProteinG ?? 120}',
    );
    _fatController = TextEditingController(
      text: '${profile?.manualFatG ?? profile?.effectiveFatG ?? 70}',
    );
    _carbsController = TextEditingController(
      text: '${profile?.manualCarbsG ?? profile?.effectiveCarbsG ?? 250}',
    );
    _waterController = TextEditingController(
      text: '${profile?.manualWaterMl ?? profile?.effectiveWaterMl ?? 2000}',
    );
  }

  @override
  void dispose() {
    _kcalController.dispose();
    _proteinController.dispose();
    _fatController.dispose();
    _carbsController.dispose();
    _waterController.dispose();
    super.dispose();
  }

  int? _parse(TextEditingController controller) {
    return int.tryParse(controller.text.trim());
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = context.l10n;
    final kcal = _parse(_kcalController);
    final protein = _parse(_proteinController);
    final fat = _parse(_fatController);
    final carbs = _parse(_carbsController);
    final water = _parse(_waterController);
    final valid = kcal != null &&
        kcal >= 800 &&
        kcal <= 6000 &&
        protein != null &&
        protein >= 20 &&
        protein <= 400 &&
        fat != null &&
        fat >= 10 &&
        fat <= 250 &&
        carbs != null &&
        carbs >= 20 &&
        carbs <= 800 &&
        water != null &&
        water >= 500 &&
        water <= 8000;
    if (!valid) {
      setState(() => _error = l10n.invalidNumber);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await AppScope.read(context).session.updateTargets(
            TargetOverrideRequest(
              manualTargetKcal: kcal,
              manualProteinG: protein,
              manualFatG: fat,
              manualCarbsG: carbs,
              manualWaterMl: water,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  Future<void> _clearOverrides() async {
    if (_saving) return;
    final l10n = context.l10n;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await AppScope.read(context).session.updateTargets(
            const TargetOverrideRequest(clearOverrides: true),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final profile = AppScope.of(context).session.profile;
    final kcalValue = _parse(_kcalController);
    final lowKcal = kcalValue != null && kcalValue < 1200;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.editTargetsTitle)),
      body: profile == null
          ? AppEmptyState(
              icon: Icons.info_outline_rounded,
              title: l10n.notFound,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
              children: [
                Card(
                  color: context.colors.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_outlined,
                              color: context.colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(l10n.autoTargets, style: text.titleSmall),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${l10n.manualKcal}: '
                          '${formatInt(profile.calculatedTargetKcal)} kcal',
                          style: text.bodySmall,
                        ),
                        Text(
                          '${l10n.manualProtein}: '
                          '${profile.calculatedProteinG} g · '
                          '${l10n.manualFat}: ${profile.calculatedFatG} g · '
                          '${l10n.manualCarbs}: ${profile.calculatedCarbsG} g',
                          style: text.bodySmall,
                        ),
                        Text(
                          '${l10n.manualWater}: '
                          '${formatMl(profile.calculatedWaterMl)}',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.targetsInfo,
                  style: text.bodySmall?.copyWith(color: context.nutri.muted),
                ),
                const SizedBox(height: 14),
                Text(
                  profile.hasManualOverrides
                      ? l10n.manualTargets
                      : l10n.autoTargets,
                  style: text.labelLarge,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _kcalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: l10n.manualKcal,
                    suffixText: 'kcal',
                    prefixIcon: const Icon(
                      Icons.local_fire_department_outlined,
                    ),
                  ),
                  onChanged: (_) {
                    setState(() {
                      if (_error != null) _error = null;
                    });
                  },
                ),
                if (lowKcal) ...[
                  const SizedBox(height: 8),
                  InlineErrorBanner(message: l10n.minKcalWarning),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _proteinController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.manualProtein,
                          suffixText: 'g',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _fatController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.manualFat,
                          suffixText: 'g',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _carbsController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.manualCarbs,
                          suffixText: 'g',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _waterController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.manualWater,
                          suffixText: 'ml',
                        ),
                      ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  InlineErrorBanner(message: _error!),
                ],
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _clearOverrides,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: Text(l10n.clearOverrides),
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton(
          onPressed: _saving || profile == null ? null : _save,
          child: Text(_saving ? l10n.saving : l10n.save),
        ),
      ),
    );
  }
}
