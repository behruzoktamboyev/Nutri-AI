import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import 'otp_screen.dart';
import 'waitlist_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.pilotInviteOnly = false});

  final bool pilotInviteOnly;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _inviteController = TextEditingController();
  bool _consent = false;
  bool _obscure = true;
  bool _loading = false;
  bool _pilotInviteOnly = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pilotInviteOnly = widget.pilotInviteOnly;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPilotStatus());
  }

  Future<void> _loadPilotStatus() async {
    try {
      final status =
          await AppScope.read(context).session.getPilotStatus();
      if (!mounted) return;
      setState(() => _pilotInviteOnly = status.pilotInviteOnly);
    } catch (_) {
      // Keep the passed-in value.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _inviteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_consent) {
      setState(() => _error = l10n.consentRequired);
      return;
    }
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    if (phone.isEmpty && email.isEmpty) {
      setState(() => _error = l10n.contactRequired);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AppScope.read(context).session.register(
            phone: phone.isEmpty ? null : phone,
            email: email.isEmpty ? null : email,
            password: _passwordController.text,
            fullName: _nameController.text,
            inviteCode: _inviteController.text,
          );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(context, error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.registerTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.loginSubtitle,
                  style: text.bodyMedium?.copyWith(
                    color: context.nutri.muted,
                  ),
                ),
                if (_pilotInviteOnly) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: context.colors.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lock_clock_outlined,
                            size: 18,
                            color: context.colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${l10n.pilotTitle}. ${l10n.pilotInviteHint}',
                              style: text.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (_error != null) ...[
                  InlineErrorBanner(message: _error!),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.fullNameLabel,
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: '${l10n.phoneLabel} (${l10n.optional})',
                    hintText: l10n.phoneExample,
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: '${l10n.emailLabel} (${l10n.optional})',
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.passwordLabel,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip:
                          _obscure ? l10n.showPassword : l10n.hidePassword,
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').length < 6) return l10n.passwordMin;
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _inviteController,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: _pilotInviteOnly
                        ? l10n.inviteCodeLabel
                        : '${l10n.inviteCodeLabel} (${l10n.optional})',
                    prefixIcon: const Icon(Icons.key_outlined),
                  ),
                  validator: (value) {
                    if (_pilotInviteOnly && (value?.trim().isEmpty ?? true)) {
                      return l10n.inviteRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _consent,
                  onChanged: (value) =>
                      setState(() => _consent = value ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l10n.consentLabel, style: text.bodyMedium),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.register),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      l10n.alreadyHave,
                      style: text.bodyMedium?.copyWith(
                        color: context.nutri.muted,
                      ),
                    ),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: Text(l10n.loginLink),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const OtpScreen(),
                            ),
                          ),
                  child: Text(l10n.otpButton),
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const WaitlistScreen(),
                            ),
                          ),
                  child: Text(l10n.waitlistButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
