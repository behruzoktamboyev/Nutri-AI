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
    if (error.isTimeout) return l10n.loginTimeout;
    if (error.isNetwork) return l10n.networkError;
    if (error.isInviteRequired) return l10n.inviteRequired;
    if (unauthorizedAsInvalidCredentials && error.statusCode == 403) {
      return l10n.loginAccountInactive;
    }
    if (unauthorizedAsInvalidCredentials &&
        (error.isUnauthorized || error.statusCode == 400)) {
      return l10n.invalidCredentials;
    }
    if (error.code == 'PREMIUM_REQUIRED') return l10n.lockedFeature;
    if (error.isUnauthorized) return l10n.sessionExpired;
    if (error.isForbiddenRole) return l10n.forbiddenRole;
    if (error.isServerError) {
      return l10n.loginServerError('${error.statusCode ?? 500}');
    }
    final message = error.message.trim();
    if (message.isNotEmpty) return message;
  }
  if (error is FormatException || error is TypeError) {
    return l10n.loginParseError;
  }
  return l10n.errorGeneric;
}
