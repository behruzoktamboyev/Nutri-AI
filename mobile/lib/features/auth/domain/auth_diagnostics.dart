import 'package:flutter/foundation.dart';

/// Safe, redacted auth diagnostics. Never pass passwords or raw tokens here.
void authLog(String message) {
  debugPrint('[AUTH_LOGIN] $message');
}

String redactIdentifier(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return '<empty>';
  if (value.contains('@')) {
    final parts = value.split('@');
    final local = parts.first;
    final visible =
        local.isEmpty ? '' : local.substring(0, local.length >= 2 ? 2 : 1);
    return '$visible***@${parts.skip(1).join('@')}';
  }
  final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length >= 4) {
    return '***${digits.substring(digits.length - 4)}';
  }
  return '***';
}

String redactUrl(String raw) {
  final uri = Uri.tryParse(raw);
  if (uri == null) return '<invalid-url>';
  final port = uri.hasPort ? ':${uri.port}' : '';
  return '${uri.scheme}://${uri.host}$port${uri.path}';
}

String redactBody(Object? raw) {
  var text = (raw ?? '').toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  text = text.replaceAll(
    RegExp(
      r'("(?:access_token|refresh_token|token|password|api_key)"\s*:\s*")[^"]*(")',
      caseSensitive: false,
    ),
    r'$1[REDACTED]$2',
  );
  text = text.replaceAll(
    RegExp(r'Bearer\s+[A-Za-z0-9._\-]+', caseSensitive: false),
    'Bearer [REDACTED]',
  );
  if (text.length > 300) text = text.substring(0, 300);
  return text;
}

String topLevelKeys(Object? decoded) {
  if (decoded is Map) {
    final keys = decoded.keys.map((e) => e.toString()).toList()..sort();
    return keys.join(',');
  }
  return decoded == null ? '<empty>' : '<${decoded.runtimeType}>';
}
