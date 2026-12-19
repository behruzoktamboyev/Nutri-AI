import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_widgets.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _identifierController = TextEditingController();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _inviteController = TextEditingController();
  bool _isPhone = true;
  bool _codeSent = false;
  bool _loading = false;
  String? _error;
  String? _devCode;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _identifierController.dispose();
    _codeController.dispose();
    _nameController.dispose();
    _inviteController.dispose();
    super.dispose();
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    setState(() => _secondsLeft = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  bool _validateIdentifier() {
    final l10n = context.l10n;
    final raw = _identifierController.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = l10n.requiredField);
      return false;
    }
    if (_isPhone) {
      if (!RegExp(r'^\+?[0-9\s\-()]{7,}$').hasMatch(raw)) {
        setState(() => _error = l10n.invalidPhone);
        return false;
      }
    } else {
      final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(raw);
      if (!ok) {
        setState(() => _error = l10n.invalidEmail);
        return false;
      }
    }
    return true;
  }

  Future<void> _requestCode() async {
    final l10n = context.l10n;
    if (!_validateIdentifier()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final identifier = _identifierController.text.trim();
      final result = await AppScope.read(context).session.requestOtp(
            phone: _isPhone ? identifier : null,
            email: _isPhone ? null : identifier,
          );
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _devCode = result.devCode;
      });
      _startTimer(result.expiresInSeconds.clamp(30, 600));
      showAppSnackBar(context, l10n.otpSent);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    final l10n = context.l10n;
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(() => _error = l10n.invalidCode);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final identifier = _identifierController.text.trim();
      await AppScope.read(context).session.loginWithOtp(
            phone: _isPhone ? identifier : null,
            email: _isPhone ? null : identifier,
            code: code,
            fullName: _nameController.text,
            inviteCode: _inviteController.text,
          );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException && error.isUnauthorized
            ? l10n.invalidCode
            : apiErrorMessage(context, error);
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
      appBar: AppBar(title: Text(l10n.otpTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.loginSubtitle, style: text.bodyMedium),
              const SizedBox(height: 16),
              if (_error != null) ...[
                InlineErrorBanner(message: _error!),
                const SizedBox(height: 12),
              ],
              if (!_codeSent) ...[
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.phone_outlined),
                      label: Text(l10n.phoneLabel),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.email_outlined),
                      label: Text(l10n.emailLabel),
                    ),
                  ],
                  selected: {_isPhone},
                  onSelectionChanged: (value) {
                    setState(() {
                      _isPhone = value.first;
                      _error = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _identifierController,
                  keyboardType:
                      _isPhone ? TextInputType.phone : TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _requestCode(),
                  decoration: InputDecoration(
                    labelText:
                        _isPhone ? l10n.phoneLabel : l10n.emailLabel,
                    hintText: _isPhone ? l10n.phoneExample : null,
                    prefixIcon: Icon(
                      _isPhone ? Icons.phone_outlined : Icons.email_outlined,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading ? null : _requestCode,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.sendCode),
                ),
              ] else ...[
                Text(
                  l10n.otpSubtitle(_identifierController.text.trim()),
                  style: text.bodyMedium?.copyWith(
                    color: context.nutri.muted,
                  ),
                ),
                const SizedBox(height: 16),
                if (_devCode != null) ...[
                  Card(
                    color: context.colors.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        l10n.otpDevHint(_devCode!),
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: context.colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  style: text.headlineSmall?.copyWith(letterSpacing: 8),
                  decoration: InputDecoration(
                    labelText: l10n.otpLabel,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: '${l10n.fullNameLabel} (${l10n.optional})',
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _inviteController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: '${l10n.inviteCodeLabel} (${l10n.optional})',
                    prefixIcon: const Icon(Icons.key_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading ? null : _verify,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.verify),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _loading || _secondsLeft > 0
                          ? null
                          : _requestCode,
                      child: Text(
                        _secondsLeft > 0
                            ? l10n.resendIn(_secondsLeft)
                            : l10n.resend,
                      ),
                    ),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => setState(() {
                                _codeSent = false;
                                _error = null;
                                _timer?.cancel();
                                _secondsLeft = 0;
                              }),
                      child: Text(l10n.edit),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
