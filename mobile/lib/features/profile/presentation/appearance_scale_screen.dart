import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/scaling/app_scale_settings.dart';
import '../../../core/scaling/app_scale_tokens.dart';
import '../../../core/theme/app_colors.dart';

class AppearanceScaleScreen extends StatelessWidget {
  const AppearanceScaleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scale = AppScope.of(context).scale;
    final settings = scale.settings;
    final sc = context.sc;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appearanceScaleTitle)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            sc.gap(16),
            sc.gap(12),
            sc.gap(16),
            sc.gap(32),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LivePreviewCard(
                title: l10n.scalePreviewTitle,
                macros: l10n.scalePreviewMacros,
                eatenLabel: l10n.scalePreviewEaten,
              ),
              SizedBox(height: sc.gap(16)),
              _ScaleSection(
                title: l10n.fontScaleLabel,
                valueLabel: '${(settings.fontScale * 100).round()}%',
                caption:
                    '${l10n.followSystemFont}: ${(sc.font * 100).round()}%',
                slider: Slider(
                  value: settings.fontScale.clamp(
                    AppScaleSettings.minFontScale,
                    AppScaleSettings.maxFontScale,
                  ),
                  min: AppScaleSettings.minFontScale,
                  max: AppScaleSettings.maxFontScale,
                  divisions: 10,
                  label: '${(settings.fontScale * 100).round()}%',
                  onChanged: scale.setFontScale,
                ),
                presets: [
                  _Preset(
                    label: l10n.scalePresetSmall,
                    value: 0.90,
                    selected: settings.fontScale == 0.90,
                    onTap: () => scale.setFontScale(0.90),
                  ),
                  _Preset(
                    label: l10n.scalePresetStandard,
                    value: 1.0,
                    selected: settings.fontScale == 1.0,
                    onTap: () => scale.setFontScale(1.0),
                  ),
                  _Preset(
                    label: l10n.scalePresetLarge,
                    value: 1.15,
                    selected: settings.fontScale == 1.15,
                    onTap: () => scale.setFontScale(1.15),
                  ),
                  _Preset(
                    label: l10n.scalePresetXLarge,
                    value: 1.30,
                    selected: settings.fontScale == 1.30,
                    onTap: () => scale.setFontScale(1.30),
                  ),
                ],
              ),
              SizedBox(height: sc.gap(12)),
              _ScaleSection(
                title: l10n.uiScaleLabel,
                valueLabel: '${(settings.uiScale * 100).round()}%',
                caption: '${l10n.uiScaleLabel}: ${(sc.ui * 100).round()}%',
                slider: Slider(
                  value: settings.uiScale.clamp(
                    AppScaleSettings.minUiScale,
                    AppScaleSettings.maxUiScale,
                  ),
                  min: AppScaleSettings.minUiScale,
                  max: AppScaleSettings.maxUiScale,
                  divisions: 7,
                  label: '${(settings.uiScale * 100).round()}%',
                  onChanged: scale.setUiScale,
                ),
                presets: [
                  _Preset(
                    label: l10n.scalePresetCompact,
                    value: 0.90,
                    selected: settings.uiScale == 0.90,
                    onTap: () => scale.setUiScale(0.90),
                  ),
                  _Preset(
                    label: l10n.scalePresetStandard,
                    value: 1.0,
                    selected: settings.uiScale == 1.0,
                    onTap: () => scale.setUiScale(1.0),
                  ),
                  _Preset(
                    label: l10n.scalePresetWide,
                    value: 1.12,
                    selected: settings.uiScale == 1.12,
                    onTap: () => scale.setUiScale(1.12),
                  ),
                ],
              ),
              SizedBox(height: sc.gap(12)),
              Container(
                padding: EdgeInsets.all(sc.gap(12)),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(sc.radius(16)),
                  border: Border.all(
                    color: context.colors.outline.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.followSystemFont,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        Switch(
                          value: settings.followSystemFont,
                          onChanged: scale.setFollowSystemFont,
                        ),
                      ],
                    ),
                    SizedBox(height: sc.gap(4)),
                    Text(
                      '${l10n.followSystemFontCaption} '
                      '${(sc.font * 100).round()}% / ${(sc.ui * 100).round()}%',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              SizedBox(height: sc.gap(16)),
              OutlinedButton.icon(
                onPressed: scale.reset,
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(l10n.resetScaleSettings),
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.fromHeight(sc.tap(48)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preset {
  const _Preset({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double value;
  final bool selected;
  final VoidCallback onTap;
}

class _ScaleSection extends StatelessWidget {
  const _ScaleSection({
    required this.title,
    required this.valueLabel,
    required this.caption,
    required this.slider,
    required this.presets,
  });

  final String title;
  final String valueLabel;
  final String caption;
  final Widget slider;
  final List<_Preset> presets;

  @override
  Widget build(BuildContext context) {
    final sc = context.sc;
    return Container(
      padding: EdgeInsets.all(sc.gap(12)),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(sc.radius(16)),
        border: Border.all(
          color: context.colors.outline.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: sc.gap(8),
                  vertical: sc.gap(3),
                ),
                decoration: BoxDecoration(
                  color: context.colors.primaryContainer,
                  borderRadius: BorderRadius.circular(sc.radius(999)),
                ),
                child: Text(
                  valueLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.colors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          slider,
          Text(caption, style: Theme.of(context).textTheme.bodySmall),
          SizedBox(height: sc.gap(8)),
          Wrap(
            spacing: sc.gap(6),
            runSpacing: sc.gap(6),
            children: [
              for (final preset in presets)
                ChoiceChip(
                  label: Text(preset.label),
                  selected: preset.selected,
                  onSelected: (_) => preset.onTap(),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LivePreviewCard extends StatelessWidget {
  const _LivePreviewCard({
    required this.title,
    required this.macros,
    required this.eatenLabel,
  });

  final String title;
  final String macros;
  final String eatenLabel;

  @override
  Widget build(BuildContext context) {
    final sc = context.sc;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.all(sc.gap(12)),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0C3225), AppPalette.primary],
        ),
        borderRadius: BorderRadius.circular(sc.radius(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Live preview',
            style: text.labelSmall?.copyWith(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: sc.gap(8)),
          Container(
            padding: EdgeInsets.all(sc.gap(10)),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(sc.radius(14)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: sc.s(48, min: 40, max: 58),
                  height: sc.s(48, min: 40, max: 58),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: 0.62,
                        strokeWidth: sc.stroke(4),
                        backgroundColor: context.colors.surfaceContainerHighest,
                      ),
                      Text(
                        '62%',
                        style: text.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: context.colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: sc.gap(10)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: sc.gap(3)),
                      Text(
                        macros,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall,
                      ),
                      SizedBox(height: sc.gap(6)),
                      Row(
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: context.colors.primaryContainer,
                              borderRadius:
                                  BorderRadius.circular(sc.radius(999)),
                            ),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: sc.gap(9),
                                vertical: sc.gap(4),
                              ),
                              child: Text(
                                eatenLabel,
                                style: text.labelSmall?.copyWith(
                                  color: context.colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: sc.s(18),
                            color: context.colors.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
