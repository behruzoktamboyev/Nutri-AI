import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/dietitian_repository.dart';
import '../models/dietitian_models.dart';

class DietitiansScreen extends StatefulWidget {
  const DietitiansScreen({super.key});

  @override
  State<DietitiansScreen> createState() => _DietitiansScreenState();
}

class _DietitiansScreenState extends State<DietitiansScreen> {
  List<Dietitian> _dietitians = const [];
  List<ConsentGrant> _consents = const [];
  List<Consultation> _consultations = const [];
  bool _loading = true;
  String? _error;

  int get _userId => AppScope.read(context).session.user?.id ?? 0;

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
      final repo = AppScope.read(context).dependencies.dietitianRepository;
      final userId = _userId;
      final results = await Future.wait<Object>([
        repo.listDietitians(),
        repo.listConsents(userId),
        repo.listConsultations(userId: userId),
      ]);
      if (!mounted) return;
      setState(() {
        _dietitians = results[0] as List<Dietitian>;
        _consents = results[1] as List<ConsentGrant>;
        _consultations = results[2] as List<Consultation>;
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

  bool _hasConsent(int dietitianId) {
    return _consents.any((grant) => grant.dietitianId == dietitianId);
  }

  Future<void> _revokeConsent(ConsentGrant grant) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.revokeConsentConfirm),
        content: Text(grant.dietitianName),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.revokeConsent),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.read(context).dependencies.dietitianRepository.revokeConsent(
            userId: _userId,
            dietitianId: grant.dietitianId,
          );
      if (!mounted) return;
      showAppSnackBar(context, l10n.consentRevoked);
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  Future<void> _cancelConsultation(Consultation consultation) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cancel),
        content: Text(
          '${consultation.dietitianName} · '
          '${formatDayDate(consultation.scheduledAt)} '
          '${_formatClock(consultation.scheduledAt)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.no),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.cancelConsultation),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.read(context)
          .dependencies
          .dietitianRepository
          .cancelConsultation(consultation.id);
      if (!mounted) return;
      showAppSnackBar(context, l10n.consultationCancelled);
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  Future<void> _book(Dietitian dietitian) async {
    final l10n = context.l10n;
    final booked = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BookingSheet(
        dietitian: dietitian,
        userId: _userId,
        initiallyConsented: _hasConsent(dietitian.id),
      ),
    );
    if (booked == true && mounted) {
      showAppSnackBar(context, l10n.consultationBooked);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dietitianListTitle)),
      body: _loading
          ? const CardSkeletonList(count: 4)
          : _error != null
              ? AppErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      SectionHeader(title: l10n.myConsultations),
                      if (_consultations.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            l10n.noConsultations,
                            style: text.bodySmall?.copyWith(
                              color: context.nutri.muted,
                            ),
                          ),
                        )
                      else
                        ..._consultations.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.event_available_outlined,
                                      color: context.colors.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.dietitianName,
                                            style: text.titleSmall,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${formatDayDate(item.scheduledAt)} · '
                                            '${_formatClock(item.scheduledAt)}',
                                            style: text.bodySmall,
                                          ),
                                          if (item.note != null) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              item.note!,
                                              style: text.bodySmall?.copyWith(
                                                color: context.nutri.muted,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        AppPill(
                                          label: _consultationStatusLabel(
                                            l10n,
                                            item.status,
                                          ),
                                          background: item.status ==
                                                  ConsultationStatus.upcoming
                                              ? context.nutri.infoContainer
                                              : item.status ==
                                                      ConsultationStatus.completed
                                                  ? context
                                                      .nutri.accentContainer
                                                  : context.colors
                                                      .surfaceContainerHighest,
                                          foreground: item.status ==
                                                  ConsultationStatus.upcoming
                                              ? context.nutri.info
                                              : item.status ==
                                                      ConsultationStatus.completed
                                                  ? context.colors.secondary
                                                  : context.nutri.muted,
                                        ),
                                        if (item.status ==
                                            ConsultationStatus.upcoming) ...[
                                          const SizedBox(height: 4),
                                          TextButton(
                                            onPressed: () =>
                                                _cancelConsultation(item),
                                            style: TextButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              minimumSize:
                                                  const Size(48, 32),
                                            ),
                                            child: Text(
                                              l10n.cancelConsultation,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      SectionHeader(title: l10n.consentManagement),
                      if (_consents.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            l10n.noConsents,
                            style: text.bodySmall?.copyWith(
                              color: context.nutri.muted,
                            ),
                          ),
                        )
                      else
                        ..._consents.map(
                          (grant) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                leading: Icon(
                                  Icons.verified_user_outlined,
                                  color: context.colors.primary,
                                ),
                                title: Text(grant.dietitianName),
                                subtitle: Text(
                                  '${l10n.activeConsents} · '
                                  '${formatShortDate(grant.grantedAt)}',
                                ),
                                trailing: TextButton(
                                  onPressed: () => _revokeConsent(grant),
                                  child: Text(l10n.revokeConsent),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      SectionHeader(title: l10n.dietitianListTitle),
                      ..._dietitians.map(
                        (dietitian) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _DietitianCard(
                            dietitian: dietitian,
                            consented: _hasConsent(dietitian.id),
                            onBook: () => _book(dietitian),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  String _consultationStatusLabel(
    AppLocalizations l10n,
    ConsultationStatus status,
  ) {
    return switch (status) {
      ConsultationStatus.upcoming => l10n.upcoming,
      ConsultationStatus.completed => l10n.completed,
      ConsultationStatus.cancelled => l10n.statusCancelled,
    };
  }
}

String _formatClock(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

class _DietitianCard extends StatelessWidget {
  const _DietitianCard({
    required this.dietitian,
    required this.consented,
    required this.onBook,
  });

  final Dietitian dietitian;
  final bool consented;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: context.colors.primaryContainer,
                  foregroundColor: context.colors.primary,
                  child: Text(
                    dietitian.initials,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dietitian.nameUz, style: text.titleSmall),
                      const SizedBox(height: 1),
                      Text(
                        '${l10n.dietitianSpecialty}: '
                        '${dietitian.specialtyUz}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (consented)
                  AppPill(
                    label: l10n.activeLabel,
                    background: context.nutri.accentContainer,
                    foreground: context.colors.secondary,
                    icon: Icons.verified_user_outlined,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              dietitian.bioUz,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    formatUzs(dietitian.priceUzs),
                    maxLines: 1,
                    softWrap: false,
                    style: text.labelMedium?.copyWith(
                      color: context.colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton.tonal(
                  onPressed: onBook,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(l10n.dietitianBooking),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingSheet extends StatefulWidget {
  const _BookingSheet({
    required this.dietitian,
    required this.userId,
    required this.initiallyConsented,
  });

  final Dietitian dietitian;
  final int userId;
  final bool initiallyConsented;

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  late DateTime _date;
  String _time = '10:00';
  late bool _consent;
  bool _submitting = false;
  String? _error;

  static const _times = [
    '09:00',
    '10:00',
    '11:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
  ];

  @override
  void initState() {
    super.initState();
    _date = dateOnly(DateTime.now()).add(const Duration(days: 1));
    _consent = widget.initiallyConsented;
  }

  Future<void> _pickDate() async {
    final l10n = context.l10n;
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      helpText: l10n.selectDate,
    );
    if (picked != null && mounted) {
      setState(() => _date = dateOnly(picked));
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final l10n = context.l10n;
    if (!_consent) {
      setState(() => _error = l10n.consentRequiredError);
      return;
    }
    final parts = _time.split(':');
    final hour = int.tryParse(parts[0]) ?? 10;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    final scheduled = DateTime(
      _date.year,
      _date.month,
      _date.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(DateTime.now())) {
      setState(() => _error = l10n.invalidDate);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final repo = AppScope.read(context).dependencies.dietitianRepository;
      if (!widget.initiallyConsented) {
        await repo.grantConsent(
          userId: widget.userId,
          dietitianId: widget.dietitian.id,
        );
      }
      await repo.bookConsultation(
        userId: widget.userId,
        dietitianId: widget.dietitian.id,
        scheduledAt: scheduled,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.dietitianBooking, style: text.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${widget.dietitian.nameUz} · '
              '${l10n.dietitianPrice(formatUzs(widget.dietitian.priceUzs))}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 14),
            Text(l10n.selectDate, style: text.labelLarge),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(formatDayDate(_date)),
            ),
            const SizedBox(height: 12),
            Text(l10n.selectTime, style: text.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _times
                  .map(
                    (time) => ChoiceChip(
                      label: Text(time),
                      selected: _time == time,
                      onSelected: (_) => setState(() => _time = time),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _consent,
              onChanged: (value) {
                setState(() {
                  _consent = value ?? false;
                  if (_error != null) _error = null;
                });
              },
              title: Text(l10n.consentLabelText, style: text.bodySmall),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(
                _submitting ? l10n.saving : l10n.bookConsultation,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
