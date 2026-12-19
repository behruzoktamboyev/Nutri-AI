import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diary/models/diary_models.dart';
import '../../dishes/data/dish_repository.dart';
import '../../dishes/models/dish_models.dart';
import '../models/photo_models.dart';

class PhotoReviewScreen extends StatefulWidget {
  const PhotoReviewScreen({
    super.key,
    required this.result,
    this.date,
  });

  final PhotoAnalysisResult result;
  final DateTime? date;

  @override
  State<PhotoReviewScreen> createState() => _PhotoReviewScreenState();
}

class _PhotoReviewScreenState extends State<PhotoReviewScreen> {
  late PhotoCandidate _candidate;
  late double _grams;
  late double _baseGrams;
  final Set<String> _selectedAdditions = {};
  MealSlot _slot = MealSlot.lunch;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _slot = _slotFromTime();
    if (widget.result.candidates.isNotEmpty) {
      _candidate = widget.result.candidates.first;
      _grams = _candidate.weightG;
      _baseGrams = _candidate.weightG;
    } else {
      _candidate = const PhotoCandidate(
        nameUz: '',
        confidence: 0,
        weightG: 100,
        kcal: 0,
        proteinG: 0,
        fatG: 0,
        carbsG: 0,
        isEstimateFromDb: false,
      );
      _grams = 100;
      _baseGrams = 100;
    }
  }

  MealSlot _slotFromTime() {
    final hour = DateTime.now().hour;
    if (hour < 11) return MealSlot.breakfast;
    if (hour < 16) return MealSlot.lunch;
    if (hour < 21) return MealSlot.dinner;
    return MealSlot.snack;
  }

  void _selectCandidate(PhotoCandidate candidate) {
    setState(() {
      _candidate = candidate;
      _grams = candidate.weightG;
      _baseGrams = candidate.weightG;
    });
  }

  Future<void> _switchDish() async {
    final repo = AppScope.read(context).dependencies.dishRepository;
    final dish = await showModalBottomSheet<DishSummary>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DishPickerSheet(repository: repo),
    );
    if (dish == null || !mounted) return;
    final weight = dish.defaultPortionG.toDouble();
    setState(() {
      _candidate = PhotoCandidate(
        nameUz: dish.nameUz,
        confidence: 1,
        weightG: weight,
        kcal: dish.kcalForGrams(weight),
        proteinG: dish.proteinForGrams(weight),
        fatG: dish.fatForGrams(weight),
        carbsG: dish.carbsForGrams(weight),
        dishId: dish.id,
      );
      _grams = weight;
      _baseGrams = weight;
      _error = null;
    });
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final result = widget.result;
    if (_candidate.nameUz.isEmpty) {
      setState(() => _error = l10n.dishNotFound);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final totals = _totals();
      final initial = result.candidates.isNotEmpty
          ? result.candidates.first
          : _candidate;
      final selectedNames = result.additions
          .where((item) => _selectedAdditions.contains(item.id))
          .map((item) => item.nameUz)
          .join(', ');
      final deps = AppScope.read(context).dependencies;
      await deps.photoRepository.saveCorrection(
        PhotoCorrectionSubmission(
          analysisId: result.analysisId,
          initialCandidateName: initial.nameUz,
          initialWeightG: initial.weightG,
          initialKcal: initial.kcal,
          finalCandidateName: _candidate.nameUz,
          finalWeightG: _grams,
          finalKcal: totals.kcal,
          finalProteinG: totals.protein,
          finalFatG: totals.fat,
          finalCarbsG: totals.carbs,
          selectedAdditionIds: _selectedAdditions.toList(),
          mealSlotWire: _slot.wire,
          note: selectedNames,
        ),
      );
      await deps.diaryRepository.addEntry(
        nameUz: _candidate.nameUz,
        slot: _slot,
        weightG: _grams,
        kcal: totals.kcal,
        proteinG: totals.protein,
        fatG: totals.fat,
        carbsG: totals.carbs,
        source: FoodSource.photo,
        dishId: _candidate.dishId,
        date: widget.date,
      );
      if (!mounted) return;
      showAppSnackBar(context, l10n.photoSaved);
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  ({double kcal, double protein, double fat, double carbs}) _totals() {
    final factor =
        _candidate.weightG <= 0 ? 0.0 : _grams / _candidate.weightG;
    var kcal = _candidate.kcal * factor;
    var protein = _candidate.proteinG * factor;
    var fat = _candidate.fatG * factor;
    var carbs = _candidate.carbsG * factor;
    for (final addition in widget.result.additions) {
      if (!_selectedAdditions.contains(addition.id)) continue;
      kcal += addition.kcal;
      protein += addition.proteinG;
      fat += addition.fatG;
      carbs += addition.carbsG;
    }
    return (kcal: kcal, protein: protein, fat: fat, carbs: carbs);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final result = widget.result;
    final totals = _totals();
    final confidencePercent = (_candidate.confidence * 100).round();
    final lowConfidence = _candidate.confidence < 0.6;
    final maxGrams = (_baseGrams * 3).clamp(300, 1200).toDouble();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.photoTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.file(
                File(result.imagePath),
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: l10n.photoTitle,
                errorBuilder: (_, __, ___) => Container(
                  height: 200,
                  color: context.colors.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.image_outlined,
                    size: 56,
                    color: context.nutri.muted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.identified(_candidate.nameUz),
                                style: text.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.confidence(confidencePercent),
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (lowConfidence)
                          AppPill(
                            label: l10n.confidenceLow,
                            background: context.nutri.warningContainer,
                            foreground: context.nutri.warning,
                            icon: Icons.help_outline_rounded,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: context.nutri.infoContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        l10n.estimateNotice,
                        style: text.bodySmall?.copyWith(
                          color: context.nutri.info,
                        ),
                      ),
                    ),
                    if (result.candidates.length > 1 || lowConfidence) ...[
                      const SizedBox(height: 10),
                      Text(
                        lowConfidence
                            ? l10n.lowConfidenceTitle
                            : l10n.candidateSelect,
                        style: text.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: result.candidates.map((candidate) {
                          return ChoiceChip(
                            label: Text(
                              '${candidate.nameUz} · '
                              '${(candidate.confidence * 100).round()}%',
                            ),
                            selected: _candidate.nameUz == candidate.nameUz,
                            onSelected: (_) => _selectCandidate(candidate),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _switchDish,
                      icon: const Icon(Icons.restaurant_menu_rounded),
                      label: Text(l10n.chooseDish),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(l10n.weightGrams, style: text.titleSmall),
                        ),
                        Text(
                          formatGrams(_grams),
                          style: text.titleSmall?.copyWith(
                            color: context.colors.primary,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _grams.clamp(20, maxGrams).toDouble(),
                      min: 20,
                      max: maxGrams,
                      divisions: ((maxGrams - 20) / 5).round(),
                      label: formatGrams(_grams),
                      onChanged: (value) => setState(
                        () => _grams = (value / 5).round() * 5.0,
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(
                              () => _grams = (_baseGrams * 0.5).roundToDouble(),
                            ),
                            child: Text(l10n.presetHalf),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(
                              () => _grams = _baseGrams.roundToDouble(),
                            ),
                            child: Text(l10n.presetOne),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(
                              () => _grams = (_baseGrams * 1.5).roundToDouble(),
                            ),
                            child: Text(l10n.presetOneHalf),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(formatKcal(totals.kcal), style: text.headlineSmall),
                    const SizedBox(height: 2),
                    Text(
                      'O ${formatGrams(totals.protein)} · '
                      'Y ${formatGrams(totals.fat)} · '
                      'U ${formatGrams(totals.carbs)}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(l10n.additions, style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: result.additions.map((addition) {
                final selected = _selectedAdditions.contains(addition.id);
                return FilterChip(
                  label: Text(
                    '${addition.nameUz} · ${formatKcal(addition.kcal)}',
                  ),
                  selected: selected,
                  onSelected: (value) {
                    setState(() {
                      if (value) {
                        _selectedAdditions.add(addition.id);
                      } else {
                        _selectedAdditions.remove(addition.id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text(l10n.mealSlotLabel, style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MealSlot.values.map((slot) {
                return ChoiceChip(
                  label: Text(mealSlotLabel(l10n, slot)),
                  selected: _slot == slot,
                  onSelected: (_) => setState(() => _slot = slot),
                );
              }).toList(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(l10n.saveEntry),
            ),
          ],
        ),
      ),
    );
  }
}

class _DishPickerSheet extends StatefulWidget {
  const _DishPickerSheet({required this.repository});

  final DishRepository repository;

  @override
  State<_DishPickerSheet> createState() => _DishPickerSheetState();
}

class _DishPickerSheetState extends State<_DishPickerSheet> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<DishSummary> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.repository.searchDishes(
        query: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        limit: 40,
      );
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(context, error);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 250), _load);
                },
                decoration: InputDecoration(
                  hintText: l10n.dishSearchForPhoto,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const CardSkeletonList(count: 4)
                  : _error != null
                      ? AppErrorView(message: _error!, onRetry: _load)
                      : _items.isEmpty
                          ? AppEmptyState(
                              icon: Icons.search_off_rounded,
                              title: l10n.noDishes,
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final dish = _items[index];
                                return Card(
                                  clipBehavior: Clip.antiAlias,
                                  child: ListTile(
                                    title: Text(dish.nameUz),
                                    subtitle: Text(
                                      '${formatGrams(dish.defaultPortionG)} · '
                                      '${formatKcal(dish.defaultPortionKcal)} · '
                                      '${dishCategoryLabel(l10n, dish.category)}',
                                      style: text.bodySmall,
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap: () => Navigator.of(context).pop(dish),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
