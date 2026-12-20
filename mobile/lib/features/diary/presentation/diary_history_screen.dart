import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/diary_models.dart';

enum _HistoryMetric { kcal, water }

class DiaryHistoryScreen extends StatefulWidget {
  const DiaryHistoryScreen({super.key});

  @override
  State<DiaryHistoryScreen> createState() => _DiaryHistoryScreenState();
}

class _DiaryHistoryScreenState extends State<DiaryHistoryScreen> {
  int _days = 7;
  _HistoryMetric _metric = _HistoryMetric.kcal;
  List<DiaryHistoryPoint> _points = const [];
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
      final session = AppScope.read(context).session;
      final targetKcal = session.profile?.effectiveTargetKcal ?? 2000;
      final points = await AppScope.read(context)
          .dependencies
          .diaryRepository
          .getHistory(days: _days, targetKcal: targetKcal);
      if (!mounted) return;
      setState(() {
        _points = points;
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 7,
                        label: Text(l10n.historyDays7),
                      ),
                      ButtonSegment(
                        value: 14,
                        label: Text(l10n.historyDays14),
                      ),
                      ButtonSegment(
                        value: 30,
                        label: Text(l10n.historyDays30),
                      ),
                    ],
                    selected: {_days},
                    onSelectionChanged: (value) {
                      setState(() => _days = value.first);
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: SegmentedButton<_HistoryMetric>(
              segments: [
                ButtonSegment(
                  value: _HistoryMetric.kcal,
                  icon: const Icon(Icons.local_fire_department_outlined),
                  label: Text(l10n.historyChartKcal),
                ),
                ButtonSegment(
                  value: _HistoryMetric.water,
                  icon: const Icon(Icons.water_drop_outlined),
                  label: Text(l10n.historyChartWater),
                ),
              ],
              selected: {_metric},
              onSelectionChanged: (value) =>
                  setState(() => _metric = value.first),
            ),
          ),
          Expanded(
            child: _loading
                ? const CardSkeletonList(count: 4)
                : _error != null
                    ? AppErrorView(message: _error!, onRetry: _load)
                    : _points.every((point) => !point.hasEntries)
                        ? AppEmptyState(
                            icon: Icons.bar_chart_rounded,
                            title: l10n.historyEmpty,
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                              children: [
                                _buildChart(context),
                                const SizedBox(height: 16),
                                ..._points.reversed.map(
                                  (point) => _buildRow(context, point),
                                ),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final isWater = _metric == _HistoryMetric.water;
    final values = _points
        .map((point) => isWater ? point.waterMl : point.kcal)
        .toList();
    final average = values.isEmpty
        ? 0.0
        : values.fold<double>(0, (sum, value) => sum + value) / values.length;
    final maxValue = [
      ...values,
      if (!isWater) ..._points.map((point) => point.targetKcal),
      if (isWater) ..._points.map((point) => point.waterMl),
    ].fold<double>(1, (max, value) => value > max ? value : max);
    final targetLine = AppScope.of(context).session.profile;
    final target = isWater
        ? (targetLine?.effectiveWaterMl ?? 2500).toDouble()
        : (targetLine?.effectiveTargetKcal ?? 2000).toDouble();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isWater ? l10n.historyChartWater : l10n.historyChartKcal,
                    style: text.titleSmall,
                  ),
                ),
                Text(
                  '${l10n.averageKcal}: ${isWater ? formatMl(average) : formatKcal(average)}',
                  style: text.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${l10n.targetShort}: ${isWater ? formatMl(target) : formatKcal(target)}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 140,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(_points.length, (index) {
                  final point = _points[index];
                  final value = values[index];
                  final ratio = (value / maxValue).clamp(0.0, 1.0);
                  final withinTarget = !isWater &&
                      point.kcal >= point.targetKcal * 0.95 &&
                      point.kcal <= point.targetKcal * 1.05;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final barHeight =
                                    constraints.maxHeight * ratio;
                                return Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    height: barHeight < 2 ? 2 : barHeight,
                                    decoration: BoxDecoration(
                                      color: value <= 0
                                          ? context
                                              .colors.surfaceContainerHighest
                                          : withinTarget
                                              ? context.nutri.accent
                                              : context.colors.primary,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            point.date.day.toString(),
                            style: text.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, DiaryHistoryPoint point) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final today = dateOnly(DateTime.now());
    final daysAgo = today.difference(dateOnly(point.date)).inDays;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          title: Text(
            daysAgo == 0
                ? '${l10n.todayButton}, ${formatDayDate(point.date, Localizations.localeOf(context).languageCode)}'
                : formatDayDate(
                    point.date,
                    Localizations.localeOf(context).languageCode,
                  ),
            style: text.bodyLarge,
          ),
          subtitle: Text(
            '${formatKcal(point.kcal)} / ${formatKcal(point.targetKcal)} · '
            '${formatMl(point.waterMl)}',
            style: text.bodySmall,
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).pop(daysAgo),
        ),
      ),
    );
  }
}
