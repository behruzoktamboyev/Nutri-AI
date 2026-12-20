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
import '../models/profile_models.dart';
import 'weight_sheet.dart';

class HealthProfileScreen extends StatefulWidget {
  const HealthProfileScreen({super.key});

  @override
  State<HealthProfileScreen> createState() => _HealthProfileScreenState();
}

class _HealthProfileScreenState extends State<HealthProfileScreen> {
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _targetWeightController = TextEditingController();
  final _householdController = TextEditingController();
  final _medicationsController = TextEditingController();
  final _notesController = TextEditingController();
  final Set<String> _conditions = {};
  NutritionGoal _goal = NutritionGoal.maintain;

  List<WeightLog> _weights = const [];
  List<BodyMetricSnapshot> _metricHistory = const [];
  bool _loadingHistory = true;
  bool _initialized = false;
  bool _saving = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final profile = AppScope.read(context).session.profile;
    if (profile != null) {
      _ageController.text = profile.age.toString();
      _heightController.text = formatDecimalTrimmed(profile.heightCm);
      _weightController.text = formatDecimalTrimmed(profile.currentWeightKg);
      _targetWeightController.text =
          formatDecimalTrimmed(profile.targetWeightKg);
      _householdController.text = profile.householdSize.toString();
      _goal = profile.goal;
      _conditions.addAll(profile.healthConditions);
      _medicationsController.text = profile.medications;
      _notesController.text = profile.healthNotes;
    }
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHistory());
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    _householdController.dispose();
    _medicationsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    if (!mounted) return;
    setState(() => _loadingHistory = true);
    final repo = AppScope.read(context).dependencies.profileRepository;
    List<WeightLog> weights = const [];
    List<BodyMetricSnapshot> snapshots = const [];
    try {
      weights = await repo.listWeights();
    } catch (_) {}
    try {
      snapshots = await repo.listMetricHistory();
    } catch (_) {
      // Backend endpoint `/api/v1/profile/metric-history` may not be deployed yet.
    }
    if (!mounted) return;
    setState(() {
      _weights = weights;
      _metricHistory = snapshots;
      _loadingHistory = false;
    });
  }

  Future<void> _addWeight() async {
    final progress = AppScope.read(context).session.progress;
    final saved = await showAddWeightSheet(
      context,
      initialWeight: progress?.currentWeightKg,
    );
    if (saved == true && mounted) {
      final updatedProfile = AppScope.read(context).session.profile;
      if (updatedProfile != null) {
        _weightController.text =
            formatDecimalTrimmed(updatedProfile.currentWeightKg);
      }
      showAppSnackBar(context, context.l10n.weightSaved);
      await _loadHistory();
    }
  }

  Future<void> _save() async {
    final session = AppScope.read(context).session;
    final profile = session.profile;
    if (profile == null) return;
    final age = int.tryParse(_ageController.text.trim()) ?? profile.age;
    final height =
        double.tryParse(_heightController.text.trim().replaceAll(',', '.')) ??
            profile.heightCm;
    final weight =
        double.tryParse(_weightController.text.trim().replaceAll(',', '.')) ??
            profile.currentWeightKg;
    final targetWeight = double.tryParse(
          _targetWeightController.text.trim().replaceAll(',', '.'),
        ) ??
        profile.targetWeightKg;
    final household =
        int.tryParse(_householdController.text.trim()) ?? profile.householdSize;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await session.updateProfile(
        ProfileUpsertRequest.fromProfile(
          profile,
          age: age.clamp(10, 120),
          heightCm: height.clamp(80, 250),
          currentWeightKg: weight.clamp(25, 350),
          targetWeightKg: targetWeight.clamp(25, 350),
          goal: _goal,
          householdSize: household.clamp(1, 20),
          healthConditions: _conditions.toList(),
          medications: _medicationsController.text.trim(),
          healthNotes: _notesController.text.trim(),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _goalLabel(NutritionGoal g) {
    final l10n = context.l10n;
    return switch (g) {
      NutritionGoal.lose => l10n.goalLose,
      NutritionGoal.maintain => l10n.goalMaintain,
      NutritionGoal.gain => l10n.goalGain,
    };
  }

  String _goalWireLabel(String wire) {
    final l10n = context.l10n;
    return switch (wire) {
      'lose' => l10n.goalLose,
      'gain' => l10n.goalGain,
      _ => l10n.goalMaintain,
    };
  }

  List<String> _snapshotChanges(BodyMetricSnapshot snap) {
    final lines = <String>[];
    final prev = snap.previous;
    void addDiff(
      String key,
      String label,
      Object? current,
      String Function(Object?) fmt,
    ) {
      if (!snap.changedFields.contains(key)) return;
      final before = prev[key];
      if (before != null) {
        lines.add('$label: ${fmt(before)} → ${fmt(current)}');
      } else if (current != null) {
        lines.add('$label: ${fmt(current)}');
      }
    }

    addDiff('weight_kg', 'Vazn', snap.weightKg,
        (v) => '${formatDecimalTrimmed((v as num).toDouble())} kg');
    addDiff('target_weight_kg', 'Maqsad vazn', snap.targetWeightKg,
        (v) => '${formatDecimalTrimmed((v as num).toDouble())} kg');
    addDiff('height_cm', "Bo'y", snap.heightCm,
        (v) => '${formatDecimalTrimmed((v as num).toDouble())} sm');
    addDiff('age', 'Yosh', snap.age, (v) => '$v yosh');
    addDiff('goal', 'Maqsad', snap.goal, (v) => _goalWireLabel('$v'));
    addDiff('household_size', "Oila a'zolari", snap.householdSize, (v) => '$v');
    addDiff('calculated_target_kcal', 'Kunlik kcal', snap.calculatedTargetKcal,
        (v) => '${formatInt(v as num)} kcal');

    if (lines.isEmpty && snap.changedFields.contains('initial')) {
      final parts = <String>[
        if (snap.weightKg != null)
          '${formatDecimalTrimmed(snap.weightKg!)} kg',
        if (snap.heightCm != null)
          '${formatDecimalTrimmed(snap.heightCm!)} sm',
        if (snap.goal != null) _goalWireLabel(snap.goal!),
      ];
      lines.add("Boshlang'ich: ${parts.join(' · ')}");
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final session = AppScope.of(context).session;
    final profile = session.profile;
    final progress = session.progress;
    final catalog = buildDietTableCatalog(l10n);
    final recommendedNumber = profile == null
        ? 15
        : classifyDietTable(
            healthConditions: _conditions.toList(),
            age: int.tryParse(_ageController.text.trim()) ?? profile.age,
            gender: profile.gender,
            heightCm: double.tryParse(
                    _heightController.text.trim().replaceAll(',', '.')) ??
                profile.heightCm,
            currentWeightKg: double.tryParse(
                    _weightController.text.trim().replaceAll(',', '.')) ??
                profile.currentWeightKg,
            targetWeightKg: double.tryParse(
                    _targetWeightController.text.trim().replaceAll(',', '.')) ??
                profile.targetWeightKg,
            goal: _goal,
          );
    final recommended = catalog.firstWhere(
      (table) => table.number == recommendedNumber,
      orElse: () => catalog.last,
    );

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(l10n.healthProfileEditTitle),
        actions: [
          IconButton(
            tooltip: l10n.addWeight,
            onPressed: _addWeight,
            icon: const Icon(Icons.monitor_weight_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadHistory,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    if (progress != null) ...[
                      _WeightProgressCard(
                        progress: progress,
                        onAddWeight: _addWeight,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_error != null) ...[
                      InlineErrorBanner(message: _error!),
                      const SizedBox(height: 12),
                    ],
                    const SectionHeader(title: "Tana ko'rsatkichlari"),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _weightController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: l10n.aboutWeight,
                                      suffixText: 'kg',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _targetWeightController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: l10n.targetWeight,
                                      suffixText: 'kg',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _heightController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: l10n.aboutHeight,
                                      suffixText: 'sm',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _ageController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: l10n.aboutAge,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _householdController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: l10n.aboutHousehold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<NutritionGoal>(
                              value: _goal,
                              decoration: InputDecoration(
                                labelText: l10n.aboutGoal,
                              ),
                              items: NutritionGoal.values
                                  .map(
                                    (g) => DropdownMenuItem<NutritionGoal>(
                                      value: g,
                                      child: Text(_goalLabel(g)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _goal = value);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(l10n.healthConditionsLabel, style: text.labelLarge),
                    const SizedBox(height: 4),
                    Text(l10n.healthConditionsHint, style: text.bodySmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: healthConditionIds.map((id) {
                        final selected = _conditions.contains(id);
                        return FilterChip(
                          label: Text(healthConditionLabel(l10n, id)),
                          selected: selected,
                          onSelected: (value) {
                            setState(() {
                              if (value) {
                                _conditions.add(id);
                              } else {
                                _conditions.remove(id);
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
                      controller: _notesController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: l10n.healthNotesLabel,
                        hintText: l10n.healthNotesHint,
                        alignLabelWithHint: true,
                        prefixIcon: const Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(l10n.dietTableSectionTitle, style: text.titleSmall),
                    const SizedBox(height: 8),
                    Card(
                      color: context.colors.primaryContainer,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => DietTableDetailScreen(
                              table: recommended,
                              recommended: true,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: context.colors.primary,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  recommended.code,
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
                                    Text(
                                      recommended.title,
                                      style: text.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      recommended.description,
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
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SectionHeader(
                      title: l10n.weightHistory,
                      actionLabel: '+ ${l10n.addWeight}',
                      onAction: _addWeight,
                    ),
                    if (_loadingHistory)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_weights.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            l10n.noWeights,
                            style: text.bodySmall,
                          ),
                        ),
                      )
                    else
                      ..._weights.take(15).map(
                            (log) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Card(
                                child: ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.monitor_weight_outlined,
                                    color: context.colors.primary,
                                  ),
                                  title: Text(
                                    '${formatDecimalTrimmed(log.weightKg)} kg',
                                    style: text.titleSmall,
                                  ),
                                  subtitle: Text(
                                    [
                                      formatShortDate(log.loggedDate),
                                      if (log.note != null &&
                                          log.note!.trim().isNotEmpty)
                                        log.note!.trim(),
                                    ].join(' · '),
                                  ),
                                ),
                              ),
                            ),
                          ),
                    if (_metricHistory.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const SectionHeader(title: "Ko'rsatkichlar tarixi"),
                      ..._metricHistory.map((snap) {
                        final lines = _snapshotChanges(snap);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: context.colors.primaryContainer,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.timeline_rounded,
                                      size: 16,
                                      color: context.colors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          formatShortDate(snap.loggedAt),
                                          style: text.labelSmall?.copyWith(
                                            color: context.nutri.muted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        ...lines.map(
                                          (line) => Text(
                                            line,
                                            style: text.bodySmall?.copyWith(
                                              color: context.colors.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.save),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightProgressCard extends StatelessWidget {
  const _WeightProgressCard({
    required this.progress,
    required this.onAddWeight,
  });

  final ProfileProgress progress;
  final VoidCallback onAddWeight;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final start = progress.startWeightKg;
    final current = progress.currentWeightKg;
    final target = progress.targetWeightKg;
    final span = start - target;
    final ratio = span.abs() < 0.01
        ? 1.0
        : ((start - current) / span).clamp(0.0, 1.0);
    final remaining = progress.remainingToGoalKg.abs();
    return Card(
      color: context.colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l10n.progressToGoal, style: text.titleSmall),
                ),
                Text(
                  '${formatDecimalTrimmed(current)} kg',
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${formatDecimalTrimmed(remaining)} kg · '
              '${l10n.targetWeight}: ${formatDecimalTrimmed(target)} kg',
              style: text.bodySmall,
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: context.colors.surface,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.startWeight}: '
                    '${formatDecimalTrimmed(start)} kg',
                    style: text.bodySmall,
                  ),
                ),
                Text(
                  '${(ratio * 100).round()}%',
                  style: text.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
