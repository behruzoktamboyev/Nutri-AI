import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';
import '../l10n/l10n_ext.dart';
import '../network/api_exception.dart';

String apiErrorMessage(
  BuildContext context,
  Object error, {
  bool unauthorizedAsInvalidCredentials = false,
}) {
  return apiErrorMessageWithL10n(
    context.l10n,
    error,
    unauthorizedAsInvalidCredentials: unauthorizedAsInvalidCredentials,
  );
}

String apiErrorMessageWithL10n(
  AppLocalizations l10n,
  Object error, {
  bool unauthorizedAsInvalidCredentials = false,
}) {
  if (error is ApiException) {
    if (error.isNetwork) return l10n.networkError;
    if (error.isInviteRequired) return l10n.inviteRequired;
    if (unauthorizedAsInvalidCredentials && error.isUnauthorized) {
      return l10n.invalidCredentials;
    }
    if (error.code == 'PREMIUM_REQUIRED') return l10n.lockedFeature;
    if (error.isUnauthorized) return l10n.sessionExpired;
    if (error.isForbiddenRole) return l10n.forbiddenRole;
    final message = error.message.trim();
    if (message.isNotEmpty) return message;
  }
  return l10n.errorGeneric;
}
