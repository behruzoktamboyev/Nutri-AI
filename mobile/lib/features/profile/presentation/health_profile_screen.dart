import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diet_tables/domain/diet_table_catalog.dart';
import '../../diet_tables/presentation/diet_table_detail_screen.dart';
import '../models/profile_models.dart';

class HealthProfileScreen extends StatefulWidget {
  const HealthProfileScreen({super.key});

  @override
  State<HealthProfileScreen> createState() => _HealthProfileScreenState();
}

class _HealthProfileScreenState extends State<HealthProfileScreen> {
  final _medicationsController = TextEditingController();
  final _notesController = TextEditingController();
  final Set<String> _conditions = {};
  bool _initialized = false;
  bool _saving = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final profile = AppScope.read(context).session.profile;
    if (profile != null) {
      _conditions.addAll(profile.healthConditions);
      _medicationsController.text = profile.medications;
      _notesController.text = profile.healthNotes;
    }
    _initialized = true;
  }

  @override
  void dispose() {
    _medicationsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final session = AppScope.read(context).session;
    final profile = session.profile;
    if (profile == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await session.updateProfile(
        ProfileUpsertRequest.fromProfile(
          profile,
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final profile = AppScope.of(context).session.profile;
    final catalog = buildDietTableCatalog(l10n);
    final recommendedNumber = profile == null
        ? 15
        : classifyDietTable(
            healthConditions: _conditions.toList(),
            age: profile.age,
            gender: profile.gender,
            heightCm: profile.heightCm,
            currentWeightKg: profile.currentWeightKg,
            targetWeightKg: profile.targetWeightKg,
            goal: profile.goal,
          );
    final recommended = catalog.firstWhere(
      (table) => table.number == recommendedNumber,
      orElse: () => catalog.last,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthProfileEditTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  Text(l10n.healthStepSubtitle, style: text.bodySmall),
                  const SizedBox(height: 14),
                  if (_error != null) ...[
                    InlineErrorBanner(message: _error!),
                    const SizedBox(height: 12),
                  ],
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
                ],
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
