import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diary/presentation/quick_add_sheet.dart';
import '../../profile/presentation/paywall_sheet.dart';
import '../models/photo_models.dart';
import 'photo_review_screen.dart';

class PhotoCaptureScreen extends StatefulWidget {
  const PhotoCaptureScreen({super.key, this.date});

  final DateTime? date;

  @override
  State<PhotoCaptureScreen> createState() => _PhotoCaptureScreenState();
}

class _PhotoCaptureScreenState extends State<PhotoCaptureScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _noteController = TextEditingController();
  String? _imagePath;
  bool _analyzing = false;
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final l10n = context.l10n;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() {
        _imagePath = file.path;
        _error = null;
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() => _error = l10n.cameraPermission);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = l10n.imagePickFailed);
    }
  }

  Future<void> _analyze() async {
    final l10n = context.l10n;
    if (_imagePath == null) {
      setState(() => _error = l10n.imageRequired);
      return;
    }
    setState(() {
      _analyzing = true;
      _error = null;
    });
    try {
      final result = await AppScope.read(context)
          .dependencies
          .photoRepository
          .analyze(
            imagePath: _imagePath!,
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
          );
      if (!mounted) return;
      setState(() => _analyzing = false);
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => PhotoReviewScreen(result: result, date: widget.date),
        ),
      );
      if (saved == true && mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  Future<void> _manualFallback() async {
    final entry = await showQuickAddSheet(
      context,
      manualOnly: true,
      date: widget.date,
    );
    if (entry != null && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final session = AppScope.of(context).session;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.photoTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Card(
              color: session.isPremium
                  ? context.nutri.accentContainer
                  : context.colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      session.isPremium
                          ? Icons.verified_rounded
                          : Icons.workspace_premium_outlined,
                      color: context.colors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.photoTrialHint,
                        style: text.bodySmall?.copyWith(
                          color: context.colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                    if (!session.isPremium)
                      TextButton(
                        onPressed: () => showPaywallSheet(
                          context,
                          reason: l10n.photoTrialHint,
                        ),
                        child: Text(l10n.upgradePremium),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_imagePath == null)
              Container(
                height: 220,
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.colors.outline),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.photo_camera_outlined,
                      size: 52,
                      color: context.colors.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(l10n.photoCaptureTitle, style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      l10n.photoCaptureBody,
                      style: text.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    Image.file(
                      File(_imagePath!),
                      height: 240,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      semanticLabel: l10n.photoTitle,
                      errorBuilder: (_, __, ___) => Container(
                        height: 240,
                        color: context.colors.surfaceContainerHighest,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.image_outlined,
                          size: 56,
                          color: context.nutri.muted,
                        ),
                      ),
                    ),
                    if (_analyzing)
                      Positioned.fill(
                        child: Container(
                          color: context.colors.scrim.withOpacity(0.35),
                          alignment: Alignment.center,
                          child: const CircularProgressIndicator(),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _analyzing ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(
                      _imagePath == null ? l10n.takePhoto : l10n.photoTakeNew,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _analyzing
                      ? null
                      : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.chooseGallery),
                ),
              ],
            ),
            if (_analyzing) ...[
              const SizedBox(height: 16),
              Text(
                l10n.analyzing,
                style: text.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _noteController,
              enabled: !_analyzing,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.noteLabel,
                hintText: l10n.photoNoteHint,
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              InlineErrorBanner(message: _error!),
              const SizedBox(height: 8),
              if (_imagePath != null)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _analyzing ? null : _analyze,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l10n.retry),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _analyzing ? null : _manualFallback,
                        icon: const Icon(Icons.edit_note_rounded),
                        label: Text(l10n.manualEntry),
                      ),
                    ),
                  ],
                ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _analyzing ? null : _analyze,
              icon: _analyzing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_rounded),
              label: Text(
                _analyzing ? l10n.analyzing : l10n.photoAnalyze,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _analyzing ? null : _manualFallback,
                child: Text(l10n.manualEntry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
