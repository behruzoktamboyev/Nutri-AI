import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diet_tables/domain/diet_table_catalog.dart';
import '../../diet_tables/presentation/diet_table_detail_screen.dart';
import '../../diet_tables/presentation/diet_table_widgets.dart';
import '../domain/nutrition_calculator.dart';
import '../models/profile_models.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 7;

  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _targetWeightController = TextEditingController();
  final _dislikedController = TextEditingController();
  final _medicationsController = TextEditingController();
  final _healthNotesController = TextEditingController();

  int _step = 0;
  Gender _gender = Gender.female;
  ActivityLevel _activity = ActivityLevel.moderate;
  NutritionGoal _goal = NutritionGoal.lose;
  int _mealsPerDay = 3;
  int _householdSize = 1;
  String _homeHabit = 'balanced';
  String _budget = 'standard';
  final Set<String> _restrictions = {};
  final Set<String> _allergies = {};
  final Set<String> _healthConditions = {};
  final List<String> _disliked = [];
  NutritionEstimate? _estimate;
  bool _manualEdited = false;
  int? _manualKcal;
  int? _manualProtein;
  int? _manualFat;
  int? _manualCarbs;
  int? _manualWater;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    _dislikedController.dispose();
    _medicationsController.dispose();
    _healthNotesController.dispose();
    super.dispose();
  }

  List<String> _restrictionOptions(BuildContext context) {
    final l10n = context.l10n;
    return [
      l10n.restrictionGluten,
      l10n.restrictionLactose,
      l10n.restrictionNuts,
      l10n.restrictionEggs,
      l10n.restrictionFish,
      l10n.restrictionVegetarian,
    ];
  }

  String _stepTitle(BuildContext context) {
    final l10n = context.l10n;
    return switch (_step) {
      0 => l10n.step1Title,
      1 => l10n.step2Title,
      2 => l10n.step3Title,
      3 => l10n.step4Title,
      4 => l10n.step5Title,
      5 => l10n.healthStepTitle,
      _ => l10n.resultTitle,
    };
  }

  NutritionEstimate _calculateEstimate() {
    return NutritionCalculator.calculate(
      age: int.parse(_ageController.text.trim()),
      gender: _gender,
      heightCm: double.parse(_heightController.text.trim().replaceAll(',', '.')),
      currentWeightKg:
          double.parse(_weightController.text.trim().replaceAll(',', '.')),
      targetWeightKg:
          double.parse(_targetWeightController.text.trim().replaceAll(',', '.')),
      activityLevel: _activity,
      goal: _goal,
    );
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_step < 5) {
      if (!(_formKey.currentState?.validate() ?? false)) {
        return;
      }
      if (_step == 2 && _mealsPerDay < 2) {
        setState(() => _mealsPerDay = 2);
      }
      setState(() {
        _step++;
        _error = null;
      });
      return;
    }
    if (_step == 5) {
      final estimate = _calculateEstimate();
      setState(() {
        _estimate = estimate;
        _manualKcal = estimate.targetKcal;
        _manualProtein = estimate.proteinG;
        _manualFat = estimate.fatG;
        _manualCarbs = estimate.carbsG;
        _manualWater = estimate.waterMl;
        _manualEdited = false;
        _step = 6;
        _error = null;
      });
    }
  }

  void _back() {
    if (_step == 0) return;
    setState(() {
      _step--;
      _error = null;
    });
  }

  Future<void> _openManualEdit() async {
    final estimate = _estimate;
    if (estimate == null) return;
    final l10n = context.l10n;
    final kcalController =
        TextEditingController(text: (_manualKcal ?? estimate.targetKcal).toString());
    final proteinController = TextEditingController(
        text: (_manualProtein ?? estimate.proteinG).toString());
    final fatController =
        TextEditingController(text: (_manualFat ?? estimate.fatG).toString());
    final carbsController =
        TextEditingController(text: (_manualCarbs ?? estimate.carbsG).toString());
    final waterController = TextEditingController(
        text: (_manualWater ?? estimate.waterMl).toString());

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        String? error;
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.editManually,
                        style: Theme.of(sheetContext).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(l10n.targetsInfo,
                        style: Theme.of(sheetContext).textTheme.bodySmall),
                    if ((int.tryParse(kcalController.text) ?? 0) > 0 &&
                        (int.tryParse(kcalController.text) ?? 0) < 1200)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          l10n.minKcalWarning,
                          style: Theme.of(sheetContext)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: sheetContext.nutri.warning),
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (error != null) ...[
                      InlineErrorBanner(message: error!),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: kcalController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l10n.manualKcal),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: proteinController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration:
                                InputDecoration(labelText: l10n.manualProtein),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: fatController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration:
                                InputDecoration(labelText: l10n.manualFat),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: carbsController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration:
                                InputDecoration(labelText: l10n.manualCarbs),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: waterController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(labelText: l10n.manualWater),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        final kcal = int.tryParse(kcalController.text.trim());
                        final protein =
                            int.tryParse(proteinController.text.trim());
                        final fat = int.tryParse(fatController.text.trim());
                        final carbs =
                            int.tryParse(carbsController.text.trim());
                        final water = int.tryParse(waterController.text.trim());
                        if (kcal == null ||
                            protein == null ||
                            fat == null ||
                            carbs == null ||
                            water == null ||
                            kcal < 800 ||
                            water < 500) {
                          setSheetState(() => error = l10n.invalidNumber);
                          return;
                        }
                        _manualKcal = kcal;
                        _manualProtein = protein;
                        _manualFat = fat;
                        _manualCarbs = carbs;
                        _manualWater = water;
                        _manualEdited = true;
                        Navigator.of(sheetContext).pop(true);
                      },
                      child: Text(l10n.save),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        kcalController.text = estimate.targetKcal.toString();
                        proteinController.text = estimate.proteinG.toString();
                        fatController.text = estimate.fatG.toString();
                        carbsController.text = estimate.carbsG.toString();
                        waterController.text = estimate.waterMl.toString();
                        setSheetState(() => error = null);
                      },
                      child: Text(l10n.clearOverrides),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    kcalController.dispose();
    proteinController.dispose();
    fatController.dispose();
    carbsController.dispose();
    waterController.dispose();
    if (saved == true && mounted) {
      setState(() {});
    }
  }

  Future<void> _finish() async {
    final estimate = _estimate;
    if (estimate == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final session = AppScope.read(context).session;
    try {
      await session.completeOnboarding(
        ProfileUpsertRequest(
          age: int.parse(_ageController.text.trim()),
          gender: _gender,
          heightCm: double.parse(
            _heightController.text.trim().replaceAll(',', '.'),
          ),
          currentWeightKg: double.parse(
            _weightController.text.trim().replaceAll(',', '.'),
          ),
          targetWeightKg: double.parse(
            _targetWeightController.text.trim().replaceAll(',', '.'),
          ),
          activityLevel: _activity,
          goal: _goal,
          mealsPerDay: _mealsPerDay.clamp(2, 6),
          dietaryRestrictions: _restrictions.toList(),
          allergies: _allergies.toList(),
          dislikedFoods: List.unmodifiable(_disliked),
          homeCookingHabit: _homeHabit,
          budgetLevel: _budget,
          householdSize: _householdSize.clamp(1, 20),
          healthConditions: _healthConditions.toList(),
          medications: _medicationsController.text.trim(),
          healthNotes: _healthNotesController.text.trim(),
        ),
      );
      if (_manualEdited) {
        await session.updateTargets(
          TargetOverrideRequest(
            manualTargetKcal: _manualKcal,
            manualProteinG: _manualProtein,
            manualFatG: _manualFat,
            manualCarbsG: _manualCarbs,
            manualWaterMl: _manualWater,
          ),
        );
      }
      await session.refreshProfileAndProgress();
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
    final session = AppScope.of(context).session;
    return Scaffold(
      appBar: AppBar(
        leading: _step > 0
            ? IconButton(
                tooltip: l10n.back,
                onPressed: _saving ? null : _back,
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
        title: Text(l10n.onboardingTitle),
        actions: [
          IconButton(
            tooltip: l10n.logout,
            onPressed: _saving ? null : session.logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (_step + 1) / _totalSteps,
                            minHeight: 6,
                            backgroundColor:
                                context.colors.surfaceContainerHighest,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        l10n.stepProgress(_step + 1, _totalSteps),
                        style: text.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(_stepTitle(context), style: text.titleLarge),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    if (_step < 6)
                      Text(
                        l10n.onboardingSubtitle,
                        style: text.bodyMedium?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (_error != null) ...[
                      InlineErrorBanner(message: _error!),
                      const SizedBox(height: 12),
                    ],
                    ..._buildStep(context),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_step == 6)
                      FilledButton(
                        onPressed: _saving ? null : _finish,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(l10n.startPlan),
                      )
                    else
                      FilledButton(
                        onPressed: _saving ? null : _next,
                        child: Text(l10n.continueLabel),
                      ),
                    if (_step > 0 && _step < 6)
                      Align(
                        child: TextButton(
                          onPressed: _saving ? null : _back,
                          child: Text(l10n.back),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildStep(BuildContext context) {
    final l10n = context.l10n;
    return switch (_step) {
      0 => _basicStep(context),
      1 => _goalStep(context),
      2 => _nutritionStep(context),
      3 => _habitsStep(context),
      4 => _householdStep(context),
      5 => _healthStep(context),
      _ => _resultStep(context),
    };
  }

  String? _numberValidator(
    BuildContext context,
    String? raw, {
    required double min,
    required double max,
    required String rangeMessage,
    bool isInt = false,
  }) {
    final l10n = context.l10n;
    final value = raw?.trim().replaceAll(',', '.') ?? '';
    if (value.isEmpty) return l10n.requiredField;
    final parsed = isInt ? int.tryParse(value)?.toDouble() : double.tryParse(value);
    if (parsed == null) return rangeMessage;
    if (parsed < min || parsed > max) return rangeMessage;
    return null;
  }

  List<Widget> _basicStep(BuildContext context) {
    final l10n = context.l10n;
    return [
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _ageController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: l10n.ageLabel,
                prefixIcon: const Icon(Icons.cake_outlined),
              ),
              validator: (value) => _numberValidator(
                context,
                value,
                min: 14,
                max: 100,
                rangeMessage: l10n.invalidAge,
                isInt: true,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: _heightController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.heightLabel,
                prefixIcon: const Icon(Icons.height_rounded),
              ),
              validator: (value) => _numberValidator(
                context,
                value,
                min: 100,
                max: 250,
                rangeMessage: l10n.invalidHeight,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(l10n.genderLabel, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      SegmentedButton<Gender>(
        segments: [
          ButtonSegment(
            value: Gender.female,
            icon: const Icon(Icons.female_rounded),
            label: Text(l10n.genderFemale),
          ),
          ButtonSegment(
            value: Gender.male,
            icon: const Icon(Icons.male_rounded),
            label: Text(l10n.genderMale),
          ),
        ],
        selected: {_gender},
        onSelectionChanged: (value) => setState(() => _gender = value.first),
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _weightController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: l10n.currentWeightLabel,
          prefixIcon: const Icon(Icons.monitor_weight_outlined),
        ),
        validator: (value) => _numberValidator(
          context,
          value,
          min: 30,
          max: 300,
          rangeMessage: l10n.invalidWeight,
        ),
      ),
    ];
  }

  List<Widget> _goalStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return [
      TextFormField(
        controller: _targetWeightController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: l10n.targetWeightLabel,
          prefixIcon: const Icon(Icons.flag_outlined),
        ),
        validator: (value) => _numberValidator(
          context,
          value,
          min: 30,
          max: 300,
          rangeMessage: l10n.invalidWeight,
        ),
      ),
      const SizedBox(height: 16),
      Text(l10n.goalLabel, style: text.labelLarge),
      const SizedBox(height: 8),
      SegmentedButton<NutritionGoal>(
        segments: [
          ButtonSegment(
            value: NutritionGoal.lose,
            label: Text(l10n.goalLose),
          ),
          ButtonSegment(
            value: NutritionGoal.maintain,
            label: Text(l10n.goalMaintain),
          ),
          ButtonSegment(
            value: NutritionGoal.gain,
            label: Text(l10n.goalGain),
          ),
        ],
        selected: {_goal},
        onSelectionChanged: (value) => setState(() => _goal = value.first),
      ),
      const SizedBox(height: 20),
      Text(l10n.activityLabel, style: text.labelLarge),
      const SizedBox(height: 8),
      ...ActivityLevel.values.map(
        (level) => _SelectableOptionCard(
          title: switch (level) {
            ActivityLevel.sedentary => l10n.activitySedentary,
            ActivityLevel.light => l10n.activityLight,
            ActivityLevel.moderate => l10n.activityModerate,
            ActivityLevel.active => l10n.activityActive,
            ActivityLevel.veryActive => l10n.activityVeryActive,
          },
          subtitle: switch (level) {
            ActivityLevel.sedentary => l10n.activitySedentaryDesc,
            ActivityLevel.light => l10n.activityLightDesc,
            ActivityLevel.moderate => l10n.activityModerateDesc,
            ActivityLevel.active => l10n.activityActiveDesc,
            ActivityLevel.veryActive => l10n.activityVeryActiveDesc,
          },
          selected: _activity == level,
          onTap: () => setState(() => _activity = level),
        ),
      ),
    ];
  }

  List<Widget> _nutritionStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final restrictions = _restrictionOptions(context);
    final allergies = [
      l10n.restrictionGluten,
      l10n.restrictionLactose,
      l10n.restrictionNuts,
      l10n.restrictionEggs,
      l10n.restrictionFish,
    ];
    return [
      Row(
        children: [
          Expanded(
            child: Text(l10n.mealsPerDayLabel, style: text.labelLarge),
          ),
          IconButton(
            tooltip: l10n.remove,
            onPressed: _mealsPerDay > 2
                ? () => setState(() => _mealsPerDay--)
                : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          SizedBox(
            width: 32,
            child: Text(
              '$_mealsPerDay',
              textAlign: TextAlign.center,
              style: text.titleMedium,
            ),
          ),
          IconButton(
            tooltip: l10n.add,
            onPressed: _mealsPerDay < 6
                ? () => setState(() => _mealsPerDay++)
                : null,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Text(l10n.restrictionsLabel, style: text.labelLarge),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: restrictions.map((item) {
          return FilterChip(
            label: Text(item),
            selected: _restrictions.contains(item),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _restrictions.add(item);
                } else {
                  _restrictions.remove(item);
                }
              });
            },
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      Text(l10n.allergiesLabel, style: text.labelLarge),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: allergies.map((item) {
          return FilterChip(
            label: Text(item),
            selected: _allergies.contains(item),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _allergies.add(item);
                } else {
                  _allergies.remove(item);
                }
              });
            },
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      Text(l10n.dislikedLabel, style: text.labelLarge),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _dislikedController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addDisliked(),
              decoration: InputDecoration(
                hintText: l10n.dislikedLabel,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: l10n.addDisliked,
            onPressed: _addDisliked,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      if (_disliked.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _disliked
              .map(
                (item) => InputChip(
                  label: Text(item),
                  onDeleted: () => setState(() => _disliked.remove(item)),
                ),
              )
              .toList(),
        ),
      ],
    ];
  }

  void _addDisliked() {
    final value = _dislikedController.text.trim();
    if (value.isEmpty) return;
    if (!_disliked.contains(value)) {
      setState(() => _disliked.add(value));
    }
    _dislikedController.clear();
  }

  List<Widget> _habitsStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return [
      Text(l10n.homeCookingLabel, style: text.labelLarge),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'mostly_home', label: Text(l10n.habitMostlyHome)),
          ButtonSegment(value: 'balanced', label: Text(l10n.habitBalanced)),
          ButtonSegment(value: 'mostly_order', label: Text(l10n.habitMostlyOrder)),
        ],
        selected: {_homeHabit},
        onSelectionChanged: (value) =>
            setState(() => _homeHabit = value.first),
      ),
      const SizedBox(height: 20),
      Text(l10n.budgetLabel, style: text.labelLarge),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'economy', label: Text(l10n.budgetEconomy)),
          ButtonSegment(value: 'standard', label: Text(l10n.budgetStandard)),
          ButtonSegment(value: 'flexible', label: Text(l10n.budgetFlexible)),
        ],
        selected: {_budget},
        onSelectionChanged: (value) => setState(() => _budget = value.first),
      ),
      const SizedBox(height: 16),
      Card(
        color: context.colors.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            l10n.premiumBenefits,
            style: text.bodySmall?.copyWith(
              color: context.colors.onPrimaryContainer,
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _householdStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(l10n.householdLabel, style: text.titleMedium),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    tooltip: l10n.remove,
                    onPressed: _householdSize > 1
                        ? () => setState(() => _householdSize--)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      '$_householdSize',
                      textAlign: TextAlign.center,
                      style: text.headlineSmall,
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: l10n.add,
                    onPressed: _householdSize < 10
                        ? () => setState(() => _householdSize++)
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.householdHint,
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _healthStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return [
      Text(
        l10n.healthStepSubtitle,
        style: text.bodySmall?.copyWith(color: context.nutri.muted),
      ),
      const SizedBox(height: 16),
      Text(l10n.healthConditionsLabel, style: text.labelLarge),
      const SizedBox(height: 4),
      Text(l10n.healthConditionsHint, style: text.bodySmall),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: healthConditionIds.map((id) {
          return FilterChip(
            label: Text(healthConditionLabel(l10n, id)),
            selected: _healthConditions.contains(id),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _healthConditions.add(id);
                } else {
                  _healthConditions.remove(id);
                }
              });
            },
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _medicationsController,
        maxLines: 2,
        decoration: InputDecoration(
          labelText: l10n.medicationsLabel,
          hintText: l10n.medicationsHint,
          prefixIcon: const Icon(Icons.medication_outlined),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _healthNotesController,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: l10n.healthNotesLabel,
          hintText: l10n.healthNotesHint,
          alignLabelWithHint: true,
          prefixIcon: const Icon(Icons.notes_rounded),
        ),
      ),
    ];
  }

  List<Widget> _resultStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final estimate = _estimate;
    if (estimate == null) return const [];
    final targetKcal = _manualEdited ? (_manualKcal ?? estimate.targetKcal) : estimate.targetKcal;
    final protein = _manualEdited ? (_manualProtein ?? estimate.proteinG) : estimate.proteinG;
    final fat = _manualEdited ? (_manualFat ?? estimate.fatG) : estimate.fatG;
    final carbs = _manualEdited ? (_manualCarbs ?? estimate.carbsG) : estimate.carbsG;
    final water = _manualEdited ? (_manualWater ?? estimate.waterMl) : estimate.waterMl;
    final currentWeight =
        double.tryParse(_weightController.text.trim().replaceAll(',', '.')) ??
            70;
    final targetWeight =
        double.tryParse(_targetWeightController.text.trim().replaceAll(',', '.')) ??
            currentWeight;
    final pace = NutritionCalculator.estimatedWeeklyPaceKg(
      currentWeightKg: currentWeight,
      targetWeightKg: targetWeight,
      targetKcal: targetKcal,
      tdeeKcal: estimate.tdeeKcal,
    );
    final heightCm =
        double.tryParse(_heightController.text.trim().replaceAll(',', '.')) ??
            165;
    final ageValue = int.tryParse(_ageController.text.trim()) ?? 30;
    final recommendedNumber = classifyDietTable(
      healthConditions: _healthConditions.toList(),
      age: ageValue,
      gender: _gender,
      heightCm: heightCm,
      currentWeightKg: currentWeight,
      targetWeightKg: targetWeight,
      goal: _goal,
    );
    final catalog = buildDietTableCatalog(l10n);
    final recommendedTable = catalog.firstWhere(
      (table) => table.number == recommendedNumber,
      orElse: () => catalog.last,
    );
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.resultTitle,
                      style: text.titleMedium,
                    ),
                  ),
                  AppPill(
                    label: _manualEdited
                        ? l10n.manualTargets
                        : l10n.calculatedTargets,
                    background: context.colors.primaryContainer,
                    foreground: context.colors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                formatKcal(targetKcal),
                style: text.displaySmall,
              ),
              Text(
                '${l10n.dailyKcal} · ${l10n.tdeeLabel} ${formatKcal(estimate.tdeeKcal)}',
                style: text.bodySmall,
              ),
              if (pace > 0) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.weeklyPace(pace.toString()),
                  style: text.bodySmall?.copyWith(
                    color: context.colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: 92,
        ),
        children: [
          MetricTile(
            label: l10n.bmrLabel,
            value: formatInt(estimate.bmrKcal),
            unit: 'kcal',
            icon: Icons.local_fire_department_outlined,
          ),
          MetricTile(
            label: l10n.tdeeLabel,
            value: formatInt(estimate.tdeeKcal),
            unit: 'kcal',
            icon: Icons.bolt_outlined,
          ),
          MetricTile(
            label: l10n.protein,
            value: protein.toString(),
            unit: 'g',
            icon: Icons.fitness_center_rounded,
          ),
          MetricTile(
            label: l10n.fat,
            value: fat.toString(),
            unit: 'g',
            icon: Icons.opacity_rounded,
          ),
          MetricTile(
            label: l10n.carbs,
            value: carbs.toString(),
            unit: 'g',
            icon: Icons.grain_rounded,
          ),
          MetricTile(
            label: l10n.dailyWater,
            value: formatInt(water),
            unit: 'ml',
            icon: Icons.water_drop_outlined,
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _saving ? null : _openManualEdit,
              icon: const Icon(Icons.tune_rounded),
              label: Text(l10n.editManually),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(l10n.dietTableSectionTitle, style: text.titleSmall),
      const SizedBox(height: 8),
      DietTableBlockCard(
        table: recommendedTable,
        recommended: true,
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => DietTableDetailScreen(
              table: recommendedTable,
              recommended: true,
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        l10n.resultNote,
        style: text.bodySmall,
        textAlign: TextAlign.center,
      ),
    ];
  }
}

class _SelectableOptionCard extends StatelessWidget {
  const _SelectableOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? context.colors.primaryContainer
            : context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? context.colors.primary : context.colors.outline,
            width: selected ? 1.4 : 0.7,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected
                      ? context.colors.primary
                      : context.nutri.muted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.bodyLarge),
                      const SizedBox(height: 2),
                      Text(subtitle, style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
