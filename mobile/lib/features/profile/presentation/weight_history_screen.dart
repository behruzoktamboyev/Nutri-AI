import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/profile_models.dart';
import 'weight_sheet.dart';

class WeightHistoryScreen extends StatefulWidget {
  const WeightHistoryScreen({super.key});

  @override
  State<WeightHistoryScreen> createState() => _WeightHistoryScreenState();
}

class _WeightHistoryScreenState extends State<WeightHistoryScreen> {
  List<WeightLog> _weights = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final weights = await AppScope.read(context)
          .dependencies
          .profileRepository
          .listWeights();
      if (!mounted) return;
      setState(() {
        _weights = weights;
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

  Future<void> _addWeight() async {
    final progress = AppScope.read(context).session.progress;
    final saved = await showAddWeightSheet(
      context,
      initialWeight: progress?.currentWeightKg,
    );
    if (saved == true && mounted) {
      showAppSnackBar(context, context.l10n.weightSaved);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final progress = AppScope.of(context).session.progress;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weightHistory),
        actions: [
          IconButton(
            tooltip: l10n.addWeight,
            onPressed: _addWeight,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: _loading
          ? const CardSkeletonList(count: 4)
          : _error != null
              ? AppErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      if (progress != null)
                        _ProgressCard(progress: progress),
                      const SizedBox(height: 14),
                      if (_weights.isEmpty)
                        AppEmptyState(
                          icon: Icons.monitor_weight_outlined,
                          title: l10n.noWeights,
                          actionLabel: l10n.addWeight,
                          onAction: _addWeight,
                        )
                      else
                        ..._weights.map(
                          (log) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: Icon(
                                  Icons.monitor_weight_outlined,
                                  color: context.colors.primary,
                                ),
                                title: Text(
                                  '${formatDecimalTrimmed(log.weightKg)} kg',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall,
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
                    ],
                  ),
                ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.progress});

  final ProfileProgress progress;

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
