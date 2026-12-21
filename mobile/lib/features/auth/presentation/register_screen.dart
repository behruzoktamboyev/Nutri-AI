import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_config.dart';
import '../../../app/app_scope.dart';
import '../../../app/session_controller.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import 'terms_privacy_screen.dart';
import 'widgets/uzbek_phone_input_formatter.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.pilotInviteOnly = false});

  final bool pilotInviteOnly;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _inviteController = TextEditingController();
  late final AnimationController _entranceController;
  late final TapGestureRecognizer _termsRecognizer;
  bool _consent = false;
  bool _obscure = true;
  bool _loading = false;
  bool _ctaPressed = false;
  bool _pilotInviteOnly = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pilotInviteOnly = widget.pilotInviteOnly;
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
    _termsRecognizer = TapGestureRecognizer()..onTap = _openTerms;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPilotStatus());
  }

  Future<void> _openTerms() async {
    if (AppConfig.termsUrl.isEmpty) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const TermsPrivacyScreen()),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.errorGeneric;
    try {
      final launched = await launchUrl(
        Uri.parse(AppConfig.termsUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _stagger(double start, double end, Widget child) {
    final anim = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (context, inner) => Opacity(
        opacity: anim.value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - anim.value)),
          child: inner,
        ),
      ),
      child: child,
    );
  }

  Future<void> _loadPilotStatus() async {
    try {
      final status = await AppScope.read(context).session.getPilotStatus();
      if (!mounted) return;
      setState(() => _pilotInviteOnly = status.pilotInviteOnly);
    } catch (_) {
      // Keep the passed-in value.
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _termsRecognizer.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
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
    final fullName = [
      _firstNameController.text.trim(),
      _lastNameController.text.trim(),
    ].where((part) => part.isNotEmpty).join(' ');
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AppScope.read(context).session.register(
            phone: phone.isEmpty ? null : phone,
            email: email.isEmpty ? null : email,
            password: _passwordController.text,
            fullName: fullName.isEmpty ? null : fullName,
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
                _stagger(
                  0.00,
                  0.45,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.registerTitle,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.loginSubtitle,
                        style: text.bodyMedium?.copyWith(
                          color: context.nutri.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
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
                const SizedBox(height: 18),
                if (_error != null) ...[
                  InlineErrorBanner(message: _error!),
                  const SizedBox(height: 12),
                ],
                _stagger(
                  0.14,
                  0.65,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _firstNameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l10n.firstNameLabel,
                                prefixIcon: const Icon(
                                  Icons.person_outline_rounded,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _lastNameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l10n.lastNameLabel,
                                prefixIcon: const Icon(
                                  Icons.badge_outlined,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceContainerHighest
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: context.colors.outline.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              inputFormatters: const [
                                UzbekPhoneInputFormatter(),
                              ],
                              decoration: InputDecoration(
                                labelText:
                                    '${l10n.phoneLabel} (${l10n.optional})',
                                hintText: l10n.phoneExample,
                                prefixIcon: const Icon(
                                  Icons.phone_outlined,
                                ),
                              ),
                              validator: (value) {
                                final phone = value?.trim() ?? '';
                                if (phone.isEmpty) return null;
                                if (!SessionController.isValidUzPhone(
                                  phone,
                                )) {
                                  return l10n.invalidPhone;
                                }
                                return null;
                              },
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  const Expanded(child: Divider()),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      l10n.orDivider,
                                      style: text.labelMedium?.copyWith(
                                        color: context.nutri.muted,
                                      ),
                                    ),
                                  ),
                                  const Expanded(child: Divider()),
                                ],
                              ),
                            ),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText:
                                    '${l10n.emailLabel} (${l10n.optional})',
                                prefixIcon: const Icon(
                                  Icons.email_outlined,
                                ),
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty) return null;
                                final valid = RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                ).hasMatch(email);
                                return valid ? null : l10n.invalidEmail;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _stagger(
                  0.28,
                  0.82,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: l10n.passwordLabel,
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? l10n.showPassword
                                : l10n.hidePassword,
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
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
                          if (_pilotInviteOnly &&
                              (value?.trim().isEmpty ?? true)) {
                            return l10n.inviteRequired;
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _stagger(
                  0.42,
                  1.00,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            value: _consent,
                            onChanged: (value) =>
                                setState(() => _consent = value ?? false),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text.rich(
                                TextSpan(
                                  style: text.bodyMedium,
                                  children: [
                                    TextSpan(
                                      text: l10n.termsConsentPrefix,
                                    ),
                                    TextSpan(
                                      text: l10n.termsLinkLabel,
                                      style: TextStyle(
                                        color: context.colors.primary,
                                        fontWeight: FontWeight.w600,
                                        decoration: TextDecoration.underline,
                                        decorationColor: context.colors.primary,
                                      ),
                                      recognizer: _termsRecognizer,
                                    ),
                                    TextSpan(
                                      text: l10n.termsConsentSuffix,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AnimatedScale(
                        scale: _ctaPressed ? 0.97 : 1.0,
                        duration: const Duration(milliseconds: 110),
                        curve: Curves.easeOut,
                        child: GestureDetector(
                          onTapDown: (_) {
                            if (!_loading) setState(() => _ctaPressed = true);
                          },
                          onTapUp: (_) {
                            if (_ctaPressed) {
                              setState(() => _ctaPressed = false);
                            }
                          },
                          onTapCancel: () {
                            if (_ctaPressed) {
                              setState(() => _ctaPressed = false);
                            }
                          },
                          child: FilledButton(
                            onPressed: _loading
                                ? null
                                : () {
                                    HapticFeedback.lightImpact();
                                    _submit();
                                  },
                            child: _loading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.register),
                          ),
                        ),
                      ),
                    ],
                  ),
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
                      onPressed:
                          _loading ? null : () => Navigator.of(context).pop(),
                      child: Text(l10n.loginLink),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
