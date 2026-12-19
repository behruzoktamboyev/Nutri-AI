import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../admin/models/admin_models.dart';
import '../../marketplace/models/marketplace_models.dart';

class KitchenMenuScreen extends StatefulWidget {
  const KitchenMenuScreen({super.key});

  @override
  State<KitchenMenuScreen> createState() => _KitchenMenuScreenState();
}

class _KitchenMenuScreenState extends State<KitchenMenuScreen> {
  List<MenuItem> _items = const [];
  bool _loading = true;
  String? _error;
  int? _togglingId;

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
      final items = await AppScope.read(context)
          .dependencies
          .portalBackend
          .listKitchenMenu();
      if (!mounted) return;
      setState(() {
        _items = items;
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

  Future<void> _openEditor([MenuItem? item]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => KitchenMenuItemEditorScreen(existing: item),
      ),
    );
    if (saved == true && mounted) {
      showAppSnackBar(context, context.l10n.dishSaved);
      await _load();
    }
  }

  Future<void> _toggle(MenuItem item, bool value) async {
    if (_togglingId != null) return;
    setState(() => _togglingId = item.id);
    try {
      await AppScope.read(context)
          .dependencies
          .portalBackend
          .setKitchenMenuItemActive(item, value);
      if (!mounted) return;
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _togglingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.menuItemsTitle),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: l10n.newDish,
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.newDish),
      ),
      body: _loading
          ? const CardSkeletonList(count: 4)
          : _error != null
              ? AppErrorView(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? AppEmptyState(
                      icon: Icons.restaurant_menu_outlined,
                      title: l10n.noDishes,
                      actionLabel: l10n.newDish,
                      onAction: () => _openEditor(),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                        itemCount: _items.length,
                        itemBuilder: (_, index) {
                          final item = _items[index];
                          final archived = !item.isActive;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _openEditor(item),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.nameUz,
                                              style: text.titleSmall,
                                            ),
                                          ),
                                          AppPill(
                                            label: archived
                                                ? l10n.archived
                                                : l10n.activeLabel,
                                            background: archived
                                                ? context.colors
                                                    .surfaceContainerHighest
                                                : context
                                                    .nutri.accentContainer,
                                            foreground: archived
                                                ? context.nutri.muted
                                                : context.colors.secondary,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${formatGrams(item.weightG)} · '
                                        '${formatKcal(item.kcal)} · '
                                        '${l10n.proteinShort} '
                                        '${formatInt(item.proteinG)} · '
                                        '${l10n.fatShort} '
                                        '${formatInt(item.fatG)} · '
                                        '${l10n.carbsShort} '
                                        '${formatInt(item.carbsG)}',
                                        style: text.bodySmall,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${formatUzs(item.priceUzs)} · '
                                        '${l10n.dailyStock}: '
                                        '${item.dailyStockQty} · '
                                        '${l10n.remainingStockLabel}: '
                                        '${item.remainingStock}',
                                        style: text.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: context.colors.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${l10n.ingredientsTitle}: '
                                        '${item.ingredientsUz.join(', ')}',
                                        style: text.bodySmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${l10n.allergensTitle}: '
                                        '${item.allergens.isEmpty ? l10n.noAllergens : item.allergens.join(', ')}',
                                        style: text.bodySmall,
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              l10n.activeToggle,
                                              style: text.labelMedium,
                                            ),
                                          ),
                                          Switch(
                                            value: item.isActive,
                                            onChanged: _togglingId == null
                                                ? (value) =>
                                                    _toggle(item, value)
                                                : null,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class KitchenMenuItemEditorScreen extends StatefulWidget {
  const KitchenMenuItemEditorScreen({super.key, this.existing});

  final MenuItem? existing;

  @override
  State<KitchenMenuItemEditorScreen> createState() =>
      _KitchenMenuItemEditorScreenState();
}

class _KitchenMenuItemEditorScreenState
    extends State<KitchenMenuItemEditorScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _weightController;
  late final TextEditingController _kcalController;
  late final TextEditingController _proteinController;
  late final TextEditingController _fatController;
  late final TextEditingController _carbsController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _ingredientsController;
  final Set<String> _allergens = {};
  final ImagePicker _picker = ImagePicker();
  bool _active = true;
  bool _touched = false;
  bool _saving = false;
  String? _error;
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _nameController = TextEditingController(text: item?.nameUz ?? '');
    _weightController = TextEditingController(
      text: item == null ? '' : formatDecimalTrimmed(item.weightG),
    );
    _kcalController = TextEditingController(
      text: item == null ? '' : formatDecimalTrimmed(item.kcal),
    );
    _proteinController = TextEditingController(
      text: item == null ? '' : formatDecimalTrimmed(item.proteinG),
    );
    _fatController = TextEditingController(
      text: item == null ? '' : formatDecimalTrimmed(item.fatG),
    );
    _carbsController = TextEditingController(
      text: item == null ? '' : formatDecimalTrimmed(item.carbsG),
    );
    _priceController = TextEditingController(
      text: item == null ? '' : '${item.priceUzs}',
    );
    _stockController = TextEditingController(
      text: item == null ? '' : '${item.dailyStockQty}',
    );
    _ingredientsController = TextEditingController(
      text: item?.ingredientsUz.join(', ') ?? '',
    );
    _allergens.addAll(item?.allergens ?? const []);
    _active = item?.isActive ?? true;
    _imagePath = item?.imageUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _kcalController.dispose();
    _proteinController.dispose();
    _fatController.dispose();
    _carbsController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  double? _parseDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim().replaceAll(',', '.'));
  }

  int? _parseInt(TextEditingController controller) {
    return int.tryParse(controller.text.trim());
  }

  List<String> _splitList(String raw) {
    return raw
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
  }

  Map<String, String> _errors(AppLocalizations l10n) {
    final errors = <String, String>{};
    final invalid = l10n.invalidNumber;
    if (_nameController.text.trim().isEmpty) {
      errors['name'] = l10n.mandatoryFieldsError;
    }
    final weight = _parseDouble(_weightController);
    if (weight == null) {
      errors['weight'] = invalid;
    } else if (weight <= 0) {
      errors['weight'] = l10n.mandatoryFieldsError;
    }
    final kcal = _parseDouble(_kcalController);
    if (kcal == null) {
      errors['kcal'] = invalid;
    } else if (kcal <= 0) {
      errors['kcal'] = l10n.mandatoryFieldsError;
    }
    final protein = _parseDouble(_proteinController);
    if (protein == null) {
      errors['protein'] = invalid;
    } else if (protein < 0) {
      errors['protein'] = l10n.mandatoryFieldsError;
    }
    final fat = _parseDouble(_fatController);
    if (fat == null) {
      errors['fat'] = invalid;
    } else if (fat < 0) {
      errors['fat'] = l10n.mandatoryFieldsError;
    }
    final carbs = _parseDouble(_carbsController);
    if (carbs == null) {
      errors['carbs'] = invalid;
    } else if (carbs < 0) {
      errors['carbs'] = l10n.mandatoryFieldsError;
    }
    final price = _parseInt(_priceController);
    if (price == null) {
      errors['price'] = invalid;
    } else if (price <= 0) {
      errors['price'] = l10n.mandatoryFieldsError;
    }
    final stock = _parseInt(_stockController);
    if (stock == null) {
      errors['stock'] = invalid;
    } else if (stock < 0) {
      errors['stock'] = l10n.mandatoryFieldsError;
    }
    if (_splitList(_ingredientsController.text).isEmpty) {
      errors['ingredients'] = l10n.mandatoryFieldsError;
    }
    return errors;
  }

  void _onChanged() {
    setState(() {
      _touched = true;
      if (_error != null) _error = null;
    });
  }

  Future<void> _pickPhoto() async {
    final l10n = context.l10n;
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() => _imagePath = file.path);
    } on PlatformException {
      if (!mounted) return;
      setState(() => _error = l10n.cameraPermission);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = l10n.imagePickFailed);
    }
  }

  Future<void> _cloneFromDatabase() async {
    final l10n = context.l10n;
    final templates = AppScope.read(context)
        .dependencies
        .portalBackend
        .kitchenCloneTemplates();
    final selected = await showModalBottomSheet<CanonicalDish>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _CloneDishSheet(templates: templates),
    );
    if (selected == null || !mounted) return;
    final portion = selected.portionGrams;
    _nameController.text = selected.nameUz;
    _weightController.text = formatDecimalTrimmed(portion);
    _kcalController.text = formatDecimalTrimmed(
      selected.kcalPer100g * portion / 100,
    );
    _proteinController.text = formatDecimalTrimmed(
      selected.proteinPer100g * portion / 100,
    );
    _fatController.text = formatDecimalTrimmed(
      selected.fatPer100g * portion / 100,
    );
    _carbsController.text = formatDecimalTrimmed(
      selected.carbsPer100g * portion / 100,
    );
    _priceController.text = '${selected.priceUzs}';
    if (_stockController.text.trim().isEmpty) {
      _stockController.text = '20';
    }
    _ingredientsController.text = selected.nameUz;
    _allergens
      ..clear()
      ..addAll(selected.allergens);
    setState(() {
      _touched = true;
      _error = null;
    });
    showAppSnackBar(context, l10n.clonedFromDatabase);
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = context.l10n;
    final errors = _errors(l10n);
    if (errors.isNotEmpty) {
      setState(() {
        _touched = true;
        _error = l10n.mandatoryFieldsError;
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final backend = AppScope.read(context).dependencies.portalBackend;
      await backend.saveKitchenMenuItem(
        existing: widget.existing,
        nameUz: _nameController.text.trim(),
        weightG: _parseDouble(_weightController)!,
        kcal: _parseDouble(_kcalController)!,
        proteinG: _parseDouble(_proteinController)!,
        fatG: _parseDouble(_fatController)!,
        carbsG: _parseDouble(_carbsController)!,
        ingredientsUz: _splitList(_ingredientsController.text),
        allergens: _allergens.toList(),
        priceUzs: _parseInt(_priceController)!,
        dailyStockQty: _parseInt(_stockController)!,
        isActive: _active,
        imageUrl: _imagePath,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final errors = _errors(l10n);
    final valid = errors.isEmpty;
    final selectedAllergens = {..._allergens};
    final existingAllergens = widget.existing?.allergens ?? const <String>[];
    final options = <String>{
      l10n.restrictionGluten,
      l10n.allergenMilk,
      l10n.restrictionEggs,
      l10n.restrictionNuts,
      l10n.restrictionFish,
      l10n.allergenSoy,
      l10n.allergenHoney,
      ...existingAllergens,
      ...selectedAllergens,
    }.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? l10n.newDish : l10n.editDish,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
        children: [
          OutlinedButton.icon(
            onPressed: _saving ? null : _cloneFromDatabase,
            icon: const Icon(Icons.copy_all_outlined),
            label: Text(l10n.cloneFromDb),
          ),
          const SizedBox(height: 12),
          _MenuPhotoPicker(
            imagePath: _imagePath,
            onPick: _saving ? null : _pickPhoto,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: l10n.dishName,
              errorText: _touched ? errors['name'] : null,
            ),
            onChanged: (_) => _onChanged(),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.weightGrams,
                    errorText: _touched ? errors['weight'] : null,
                  ),
                  onChanged: (_) => _onChanged(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _kcalController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.kcalLabel,
                    errorText: _touched ? errors['kcal'] : null,
                  ),
                  onChanged: (_) => _onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _proteinController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.manualProtein,
                    errorText: _touched ? errors['protein'] : null,
                  ),
                  onChanged: (_) => _onChanged(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _fatController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.manualFat,
                    errorText: _touched ? errors['fat'] : null,
                  ),
                  onChanged: (_) => _onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _carbsController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.manualCarbs,
                    errorText: _touched ? errors['carbs'] : null,
                  ),
                  onChanged: (_) => _onChanged(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: l10n.priceUzsLabel,
                    errorText: _touched ? errors['price'] : null,
                  ),
                  onChanged: (_) => _onChanged(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _stockController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: l10n.dailyStock,
              errorText: _touched ? errors['stock'] : null,
            ),
            onChanged: (_) => _onChanged(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ingredientsController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: l10n.ingredientsList,
              errorText: _touched ? errors['ingredients'] : null,
            ),
            onChanged: (_) => _onChanged(),
          ),
          const SizedBox(height: 14),
          Text(l10n.allergensTitle, style: text.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: options
                .map(
                  (allergen) => FilterChip(
                    label: Text(allergen),
                    selected: _allergens.contains(allergen),
                    onSelected: _saving
                        ? null
                        : (selected) {
                            setState(() {
                              if (selected) {
                                _allergens.add(allergen);
                              } else {
                                _allergens.remove(allergen);
                              }
                              _touched = true;
                            });
                          },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.activeToggle, style: text.bodyMedium),
            value: _active,
            onChanged: _saving
                ? null
                : (value) => setState(() => _active = value),
          ),
          if (_touched && !valid) ...[
            const SizedBox(height: 4),
            InlineErrorBanner(message: l10n.mandatoryFieldsError),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            InlineErrorBanner(message: _error!),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton(
          onPressed: _saving || !valid ? null : _save,
          child: Text(_saving ? l10n.saving : l10n.save),
        ),
      ),
    );
  }
}

class _MenuPhotoPicker extends StatelessWidget {
  const _MenuPhotoPicker({required this.imagePath, required this.onPick});

  final String? imagePath;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final path = imagePath;
    Widget preview;
    if (path == null || path.trim().isEmpty) {
      preview = Container(
        height: 120,
        width: double.infinity,
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              color: context.colors.primary,
            ),
            const SizedBox(height: 6),
            Text(l10n.photoLabel, style: text.bodySmall),
          ],
        ),
      );
    } else if (path.startsWith('http')) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          path,
          height: 140,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            height: 120,
            alignment: Alignment.center,
            color: context.colors.surfaceContainerHighest,
            child: Text(l10n.photoLabel, style: text.bodySmall),
          ),
        ),
      );
    } else {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(path),
          height: 140,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            height: 120,
            alignment: Alignment.center,
            color: context.colors.surfaceContainerHighest,
            child: Text(l10n.photoLabel, style: text.bodySmall),
          ),
        ),
      );
    }
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onPick,
      child: preview,
    );
  }
}

class _CloneDishSheet extends StatelessWidget {
  const _CloneDishSheet({required this.templates});

  final List<CanonicalDish> templates;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.cloneFromDb, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.cloneDish, style: text.bodySmall),
          const SizedBox(height: 10),
          Flexible(
            child: templates.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(l10n.noDishes, textAlign: TextAlign.center),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: templates.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final dish = templates[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(dish.nameUz),
                        subtitle: Text(
                          '${formatDecimalTrimmed(dish.portionGrams)} g · '
                          '${formatDecimalTrimmed(dish.kcalPer100g * dish.portionGrams / 100)} kcal · '
                          '${formatUzs(dish.priceUzs)}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).pop(dish),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
