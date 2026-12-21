import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../l10n/generated/app_localizations.dart';

enum AiChatFailureKind {
  offline,
  timeout,
  rateLimit,
  server,
  emptyResponse,
  parseMismatch,
  unknown,
}

class AiChatException implements Exception {
  const AiChatException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.cause,
  });

  final AiChatFailureKind kind;
  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => 'AiChatException($kind, status=$statusCode): $message';
}

String sanitizeAiReplyTags(String text) {
  return text
      .replaceAll(RegExp(r'\s*\[(?:dish|ing):\d+\]', caseSensitive: false), '')
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .trim();
}

AiChatException mapToAiChatException(Object error) {
  if (error is AiChatException) return error;
  if (error is ApiException) {
    final kind = switch (error) {
      _ when error.isTimeout => AiChatFailureKind.timeout,
      _ when error.isRateLimited => AiChatFailureKind.rateLimit,
      _ when error.isServerError => AiChatFailureKind.server,
      _ when error.isNetwork => AiChatFailureKind.offline,
      _ => AiChatFailureKind.unknown,
    };
    return AiChatException(
      kind: kind,
      message: error.message,
      statusCode: error.statusCode,
      cause: error,
    );
  }
  if (error is FormatException || error is TypeError) {
    return AiChatException(
      kind: AiChatFailureKind.parseMismatch,
      message: error.toString(),
      cause: error,
    );
  }
  return AiChatException(
    kind: AiChatFailureKind.unknown,
    message: error.toString(),
    cause: error,
  );
}

void logAiChatFailure({
  required String endpoint,
  required Object error,
  int? statusCode,
  bool? timeout,
  String? responseBody,
}) {
  final body = (responseBody ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  final truncated = body.length > 240 ? body.substring(0, 240) : body;
  debugPrint(
    '[AI_CHAT_ERROR] endpoint=$endpoint '
    'status=${statusCode ?? 'n/a'} '
    'class=${error.runtimeType} '
    'timeout=${timeout ?? (error is ApiException && error.isTimeout)} '
    'body="$truncated"',
  );
}

String aiChatErrorMessage(AiChatFailureKind kind, AppLocalizations l10n) {
  return switch (kind) {
    AiChatFailureKind.offline => l10n.chatErrorOffline,
    AiChatFailureKind.timeout => l10n.chatErrorTimeout,
    AiChatFailureKind.rateLimit => l10n.chatErrorRateLimit,
    AiChatFailureKind.server => l10n.chatErrorServer,
    AiChatFailureKind.emptyResponse => l10n.chatErrorEmptyResponse,
    AiChatFailureKind.parseMismatch => l10n.chatErrorParse,
    AiChatFailureKind.unknown => l10n.chatError,
  };
}
