import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_widgets.dart';

class WaitlistScreen extends StatefulWidget {
  const WaitlistScreen({super.key});

  @override
  State<WaitlistScreen> createState() => _WaitlistScreenState();
}

class _WaitlistScreenState extends State<WaitlistScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _cityController = TextEditingController(text: 'Urganch');
  bool _loading = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final contact = _contactController.text.trim();
      final isEmail = contact.contains('@');
      await AppScope.read(context).session.joinWaitlist(
            fullName: _nameController.text,
            phone: isEmail ? null : contact,
            email: isEmail ? contact : null,
            city: _cityController.text.trim().isEmpty
                ? 'Urganch'
                : _cityController.text.trim(),
          );
      if (!mounted) return;
      setState(() => _done = true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.waitlistTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: _done
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 32),
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 56,
                      color: context.colors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.waitlistSuccess,
                      textAlign: TextAlign.center,
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.waitlistSubtitle,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(
                        color: context.nutri.muted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.back),
                    ),
                  ],
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.waitlistSubtitle,
                        style: text.bodyMedium?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_error != null) ...[
                        InlineErrorBanner(message: _error!),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: l10n.fullNameLabel,
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? l10n.requiredField
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _contactController,
                        decoration: InputDecoration(
                          labelText: l10n.phoneOrEmail,
                          prefixIcon: const Icon(Icons.contact_mail_outlined),
                        ),
                        validator: (value) {
                          final raw = value?.trim() ?? '';
                          if (raw.isEmpty) return l10n.requiredField;
                          if (raw.contains('@')) {
                            final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(raw);
                            return ok ? null : l10n.invalidEmail;
                          }
                          return RegExp(r'^\+?[0-9\s\-()]{7,}$').hasMatch(raw)
                              ? null
                              : l10n.invalidPhone;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _cityController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: l10n.cityLabel,
                          prefixIcon: const Icon(Icons.location_city_outlined),
                        ),
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? l10n.requiredField
                            : null,
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(l10n.waitlistButton),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
