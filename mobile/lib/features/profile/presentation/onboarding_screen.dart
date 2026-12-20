import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_markdown_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diet_tables/domain/diet_table_catalog.dart';
import '../../diet_tables/presentation/diet_table_detail_screen.dart';
import '../../diet_tables/presentation/diet_table_widgets.dart';
import '../domain/nutrition_calculator.dart';
import '../models/profile_models.dart';
import 'widgets/horizontal_weight_ruler.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 4;

  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _dislikedController = TextEditingController();

  int _step = 0;
  Gender _gender = Gender.female;
  final ActivityLevel _activity = ActivityLevel.moderate;
  double _targetWeight = 62.0;
  bool _targetManuallyDragged = false;
  int _mealsPerDay = 3;
  final Set<String> _restrictions = {};
  final Set<String> _allergies = {};
  final Set<String> _healthConditions = {};
  final List<String> _disliked = [];

  NutritionEstimate? _estimate;
  OnboardingConclusion? _aiConclusion;
  bool _loadingConclusion = false;
  bool _manualEdited = false;
  int? _manualKcal;
  int? _manualProtein;
  int? _manualFat;
  int? _manualCarbs;
  int? _manualWater;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _heightController.addListener(_onMetricsChanged);
    _weightController.addListener(_onMetricsChanged);
  }

  @override
  void dispose() {
    _heightController.removeListener(_onMetricsChanged);
    _weightController.removeListener(_onMetricsChanged);
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _dislikedController.dispose();
    super.dispose();
  }

  double? get _parsedHeight {
    final v = double.tryParse(_heightController.text.trim().replaceAll(',', '.'));
    if (v == null || v < 100 || v > 250) return null;
    return v;
  }

  double? get _parsedWeight {
    final v = double.tryParse(_weightController.text.trim().replaceAll(',', '.'));
    if (v == null || v < 30 || v > 300) return null;
    return v;
  }

  NutritionGoal get _inferredGoal {
    final h = _parsedHeight ?? 168.0;
    final w = _parsedWeight ?? 65.0;
    final bmi = NutritionCalculator.calculateBmi(heightCm: h, currentWeightKg: w);
    return NutritionCalculator.inferGoal(
      currentWeightKg: w,
      targetWeightKg: _targetWeight,
      bmi: bmi,
    );
  }

  void _onMetricsChanged() {
    final h = _parsedHeight;
    final w = _parsedWeight;
    if (h == null || w == null) {
      if (mounted) setState(() {});
      return;
    }
    if (!_targetManuallyDragged) {
      final suggested = NutritionCalculator.suggestedTargetWeight(
        heightCm: h,
        currentWeightKg: w,
      );
      if ((suggested - _targetWeight).abs() >= 0.1) {
        setState(() => _targetWeight = suggested);
        return;
      }
    }
    if (mounted) setState(() {});
  }

  List<String> _restrictionOptions(BuildContext context) {
    final l10n = context.l10n;
    return [
      l10n.restrictionDairy,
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
      1 => l10n.step3Title,
      2 => l10n.healthStepTitle,
      _ => l10n.aiConclusionTitle,
    };
  }

  NutritionEstimate _calculateEstimate() {
    return NutritionCalculator.calculate(
      age: int.parse(_ageController.text.trim()),
      gender: _gender,
      heightCm: double.parse(_heightController.text.trim().replaceAll(',', '.')),
      currentWeightKg:
          double.parse(_weightController.text.trim().replaceAll(',', '.')),
      targetWeightKg: _targetWeight,
      activityLevel: _activity,
      goal: _inferredGoal,
    );
  }

  Future<void> _fetchAiConclusion(NutritionEstimate localEstimate) async {
    setState(() {
      _loadingConclusion = true;
      _aiConclusion = null;
    });
    final repo = AppScope.read(context).dependencies.profileRepository;
    try {
      final conclusion = await repo.getOnboardingAiConclusion(
        OnboardingConclusionRequest(
          age: int.parse(_ageController.text.trim()),
          gender: _gender,
          heightCm: double.parse(
            _heightController.text.trim().replaceAll(',', '.'),
          ),
          currentWeightKg: double.parse(
            _weightController.text.trim().replaceAll(',', '.'),
          ),
          targetWeightKg: _targetWeight,
          goal: _inferredGoal,
          healthConditions: _healthConditions.toList(),
          allergies: _allergies.toList(),
          dislikedFoods: List.unmodifiable(_disliked),
          dietaryRestrictions: _restrictions.toList(),
        ),
      );
      if (!mounted) return;
      setState(() {
        _aiConclusion = conclusion;
        if (!_manualEdited) {
          _manualKcal = conclusion.targetKcal;
          _manualProtein = conclusion.proteinG;
          _manualFat = conclusion.fatG;
          _manualCarbs = conclusion.carbsG;
          _manualWater = conclusion.waterMl;
        }
        _loadingConclusion = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingConclusion = false);
    }
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_step < 2) {
      if (!(_formKey.currentState?.validate() ?? false)) {
        return;
      }
      if (_step == 1 && _mealsPerDay < 2) {
        setState(() => _mealsPerDay = 2);
      }
      setState(() {
        _step++;
        _error = null;
      });
      return;
    }
    if (_step == 2) {
      final estimate = _calculateEstimate();
      setState(() {
        _estimate = estimate;
        _manualKcal = estimate.targetKcal;
        _manualProtein = estimate.proteinG;
        _manualFat = estimate.fatG;
        _manualCarbs = estimate.carbsG;
        _manualWater = estimate.waterMl;
        _manualEdited = false;
        _step = 3;
        _error = null;
      });
      _fetchAiConclusion(estimate);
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
          targetWeightKg: _targetWeight,
          activityLevel: _activity,
          goal: _aiConclusion?.inferredGoal ?? _inferredGoal,
          mealsPerDay: _mealsPerDay.clamp(2, 6),
          dietaryRestrictions: _restrictions.toList(),
          allergies: _allergies.toList(),
          dislikedFoods: List.unmodifiable(_disliked),
          homeCookingHabit: 'balanced',
          budgetLevel: 'standard',
          householdSize: 1,
          healthConditions: _healthConditions.toList(),
          medications: '',
          healthNotes: '',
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
                  Text(
                    _stepTitle(context),
                    style: text.headlineSmall?.copyWith(fontSize: 22),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    if (_step == 0) ...[
                      Text(
                        l10n.onboardingSubtitle,
                        style: text.bodyMedium?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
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
                    if (_step == _totalSteps - 1)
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
                    if (_step > 0 && _step < _totalSteps - 1)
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
    return switch (_step) {
      0 => _basicAndTargetStep(context),
      1 => _nutritionStep(context),
      2 => _healthStep(context),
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

  List<Widget> _basicAndTargetStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final h = _parsedHeight;
    final w = _parsedWeight;
    final bmi = (h != null && w != null)
        ? NutritionCalculator.calculateBmi(heightCm: h, currentWeightKg: w)
        : null;
    final bmiCat = bmi != null ? NutritionCalculator.bmiCategory(bmi) : null;

    final String? bmiLabel = switch (bmiCat) {
      'underweight' => l10n.bmiStatusUnderweight,
      'normal' => l10n.bmiStatusNormal,
      'overweight' => l10n.bmiStatusOverweight,
      'obese' => l10n.bmiStatusObese,
      _ => null,
    };

    final Color bmiColor = switch (bmiCat) {
      'normal' => context.colors.primary,
      'underweight' => context.nutri.info,
      _ => context.nutri.warning,
    };

    final Color bmiBg = switch (bmiCat) {
      'normal' => context.colors.primaryContainer,
      'underweight' => context.nutri.infoContainer,
      _ => context.nutri.warningContainer,
    };

    final inferredGoalText = switch (_inferredGoal) {
      NutritionGoal.lose => l10n.goalLose,
      NutritionGoal.gain => l10n.goalGain,
      NutritionGoal.maintain => l10n.goalMaintain,
    };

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
      const SizedBox(height: 14),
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
      const SizedBox(height: 14),
      Text(l10n.genderLabel, style: text.labelLarge),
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
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: Text(
              l10n.targetWeightRulerLabel,
              style: text.titleMedium,
            ),
          ),
          if (bmi != null && bmiLabel != null)
            AppPill(
              label: 'BMI ${bmi.toStringAsFixed(1)} · $bmiLabel',
              background: bmiBg,
              foreground: bmiColor,
            ),
        ],
      ),
      const SizedBox(height: 10),
      HorizontalWeightRulerPicker(
        value: _targetWeight,
        min: 35.0,
        max: 180.0,
        onChanged: (next) {
          setState(() {
            _targetManuallyDragged = true;
            _targetWeight = next;
          });
        },
      ),
      if (bmi != null) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: context.colors.primaryContainer.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: context.colors.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 20,
                color: context.colors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.suggestedPlanForYou(inferredGoalText),
                  style: text.bodyMedium?.copyWith(
                    color: context.colors.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _nutritionStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final restrictions = _restrictionOptions(context);
    final allergies = [
      l10n.restrictionDairy,
      l10n.restrictionNuts,
      l10n.restrictionEggs,
      l10n.restrictionFish,
    ];
    return [
      Row(
        children: [
          Expanded(
            child: Text(l10n.mealsPerDayLabel, style: text.titleSmall),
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
      const SizedBox(height: 14),
      Text(l10n.restrictionsLabel, style: text.titleSmall),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: restrictions.map((item) {
          return FilterChip(
            label: Text(item, style: text.bodyMedium),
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
      const SizedBox(height: 18),
      Text(l10n.allergiesLabel, style: text.titleSmall),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: allergies.map((item) {
          return FilterChip(
            label: Text(item, style: text.bodyMedium),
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
      const SizedBox(height: 18),
      Text(l10n.dislikedLabel, style: text.titleSmall),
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

  List<Widget> _healthStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return [
      Text(
        l10n.healthConditionsLabel,
        style: text.titleMedium,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          FilterChip(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            label: Text(
              l10n.noHealthConditionsLabel,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            selected: _healthConditions.isEmpty,
            onSelected: (_) => setState(() => _healthConditions.clear()),
          ),
          ...healthConditionIds.map((id) {
            return FilterChip(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              label: Text(
                healthConditionLabel(l10n, id),
                style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
              ),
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
          }),
        ],
      ),
    ];
  }

  List<Widget> _resultStep(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final estimate = _estimate;
    if (estimate == null) return const [];
    final ai = _aiConclusion;

    final targetKcal = _manualEdited
        ? (_manualKcal ?? estimate.targetKcal)
        : (ai?.targetKcal ?? estimate.targetKcal);
    final protein = _manualEdited
        ? (_manualProtein ?? estimate.proteinG)
        : (ai?.proteinG ?? estimate.proteinG);
    final fat = _manualEdited
        ? (_manualFat ?? estimate.fatG)
        : (ai?.fatG ?? estimate.fatG);
    final carbs = _manualEdited
        ? (_manualCarbs ?? estimate.carbsG)
        : (ai?.carbsG ?? estimate.carbsG);
    final water = _manualEdited
        ? (_manualWater ?? estimate.waterMl)
        : (ai?.waterMl ?? estimate.waterMl);

    final currentWeight =
        double.tryParse(_weightController.text.trim().replaceAll(',', '.')) ??
            70;
    final pace = NutritionCalculator.estimatedWeeklyPaceKg(
      currentWeightKg: currentWeight,
      targetWeightKg: _targetWeight,
      targetKcal: targetKcal,
      tdeeKcal: estimate.tdeeKcal,
    );
    final heightCm =
        double.tryParse(_heightController.text.trim().replaceAll(',', '.')) ??
            165;
    final ageValue = int.tryParse(_ageController.text.trim()) ?? 30;
    final recommendedNumber = ai?.recommendedTableId ??
        classifyDietTable(
          healthConditions: _healthConditions.toList(),
          age: ageValue,
          gender: _gender,
          heightCm: heightCm,
          currentWeightKg: currentWeight,
          targetWeightKg: _targetWeight,
          goal: _inferredGoal,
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
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.aiConclusionTitle,
                      style: text.titleMedium,
                    ),
                  ),
                  if (ai != null)
                    AppPill(
                      label: ai.provider.toUpperCase(),
                      background: context.colors.primaryContainer,
                      foreground: context.colors.primary,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (_loadingConclusion)
                Row(
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(l10n.aiAnalyzingLabel, style: text.bodyMedium),
                    ),
                  ],
                )
              else if (ai != null) ...[
                NutriMarkdownText(data: ai.conclusionText),
                if (ai.needsDietitianReview && ai.reviewReasons.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.nutri.warningContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      ai.reviewReasons.join(' '),
                      style: text.bodySmall?.copyWith(
                        color: context.nutri.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ] else
                Text(
                  l10n.resultNote,
                  style: text.bodyMedium,
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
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
      const SizedBox(height: 12),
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
              const SizedBox(height: 10),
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
            icon: Icons.egg_alt_outlined,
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
      const SizedBox(height: 8),
      Text(
        l10n.resultNote,
        style: text.bodySmall,
        textAlign: TextAlign.center,
      ),
    ];
  }
}
