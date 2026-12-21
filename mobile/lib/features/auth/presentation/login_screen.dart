import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/auth_diagnostics.dart';
import '../models/auth_models.dart';
import 'otp_screen.dart';
import 'register_screen.dart';
import 'waitlist_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;
  bool _loading = false;
  bool _pilotInviteOnly = false;
  bool _demoLoading = true;
  List<DemoAccount> _demoAccounts = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPilotStatus();
      _loadDemoAccounts();
    });
  }

  Future<void> _loadDemoAccounts() async {
    if (!mounted) return;
    final session = AppScope.read(context).session;
    try {
      final accounts = await session.getDemoAccounts();
      if (!mounted) return;
      setState(() {
        _demoAccounts = accounts;
        _demoLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _demoAccounts = const [
          DemoAccount(
            email: 'free@nutriai.uz',
            phoneE164: '+998900000002',
            fullName: 'Aziza (Bepul)',
            role: UserRole.b2c,
            subscriptionTier: SubscriptionTier.free,
            password: 'NutriDemo123!',
          ),
        ];
        _demoLoading = false;
      });
    }
  }

  Future<void> _loadPilotStatus() async {
    if (!mounted) return;
    final session = AppScope.read(context).session;
    try {
      final status = await session.getPilotStatus();
      if (!mounted) return;
      setState(() {
        _pilotInviteOnly = status.pilotInviteOnly;
      });
    } catch (_) {
      // Pilot status is informative only; login still works without it.
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    authLog(
      'submit identifier=${redactIdentifier(_identifierController.text)} '
      'passwordLength=${_passwordController.text.length} validator=$valid',
    );
    if (!valid) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = AppScope.read(context).session;
      await session.loginWithPassword(
        identifier: _identifierController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      authLog('route from=login to=root authStatus=${session.status.name}');
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
      }
    } catch (error) {
      if (!mounted) return;
      authLog(
        'submit failed error=${error.runtimeType} '
        'status=${error is ApiException ? error.statusCode ?? 'n/a' : 'n/a'}',
      );
      setState(() {
        _error = apiErrorMessage(
          context,
          error,
          unauthorizedAsInvalidCredentials: true,
        );
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo(DemoAccount account) {
    _identifierController.text = account.identifier;
    _passwordController.text = account.password;
    setState(() => _error = null);
  }

  String _demoRoleLabel(AppLocalizations l10n, DemoAccount account) {
    final tier = account.subscriptionTier == SubscriptionTier.premium
        ? l10n.premium
        : l10n.subscriptionFree;
    return switch (account.role) {
      UserRole.b2c => tier,
      UserRole.admin => l10n.roleNameAdmin,
      UserRole.kitchen => l10n.roleNameKitchen,
      UserRole.dietitian => l10n.roleNameDietitian,
      UserRole.b2b => l10n.roleNameB2b,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (Navigator.of(context).canPop())
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: _loading
                              ? null
                              : () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          tooltip: l10n.back,
                        ),
                      )
                    else
                      const SizedBox(height: 12),
                    const Center(child: NutriLogo(size: 34)),
                    const SizedBox(height: 8),
                    Text(
                      l10n.tagline,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(
                        color: context.nutri.muted,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(l10n.loginTitle, style: text.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      l10n.loginSubtitle,
                      style: text.bodyMedium?.copyWith(
                        color: context.nutri.muted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ...[
                      InlineErrorBanner(message: _error!),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _identifierController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.email,
                        AutofillHints.telephoneNumber,
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.identifierLabel,
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        final raw = value?.trim() ?? '';
                        if (raw.isEmpty) return l10n.requiredField;
                        if (raw.contains('@')) {
                          final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(raw);
                          if (!ok) return l10n.invalidEmail;
                        } else if (!RegExp(r'^\+?[0-9\s\-()]{7,}$')
                            .hasMatch(raw)) {
                          return l10n.invalidPhone;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      autofillHints: const [AutofillHints.password],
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
                        if ((value ?? '').isEmpty) return l10n.requiredField;
                        return null;
                      },
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => showAppSnackBar(
                          context,
                          l10n.forgotPasswordInfo,
                        ),
                        child: Text(l10n.forgotPassword),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.loginButton),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            l10n.orDivider,
                            style: text.bodySmall,
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _loading
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const OtpScreen(),
                                ),
                              ),
                      icon: const Icon(Icons.sms_outlined),
                      label: Text(l10n.otpButton),
                    ),
                    if (_demoLoading) ...[
                      const SizedBox(height: 12),
                      const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ] else if (_demoAccounts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.demoAccessTitle,
                                style: text.titleSmall,
                              ),
                              const SizedBox(height: 6),
                              ..._demoAccounts.map(
                                (account) => InkWell(
                                  onTap: _loading
                                      ? null
                                      : () => _fillDemo(account),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${_demoRoleLabel(l10n, account)} · '
                                                '${account.identifier}',
                                                style: text.bodySmall?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      context.colors.onSurface,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${account.password} · '
                                                '${l10n.loginDemoFill}',
                                                style: text.labelSmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          Icons.touch_app_outlined,
                                          size: 18,
                                          color: context.colors.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (_pilotInviteOnly) ...[
                      const SizedBox(height: 12),
                      Card(
                        color: context.colors.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.lock_clock_outlined,
                                    size: 18,
                                    color: context.colors.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(l10n.pilotTitle, style: text.titleSmall),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(l10n.pilotBody, style: text.bodySmall),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const WaitlistScreen(),
                                    ),
                                  ),
                                  child: Text(l10n.waitlistButton),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.noAccount,
                          style: text.bodyMedium?.copyWith(
                            color: context.nutri.muted,
                          ),
                        ),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => RegisterScreen(
                                        pilotInviteOnly: _pilotInviteOnly,
                                      ),
                                    ),
                                  ),
                          child: Text(l10n.registerLink),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
