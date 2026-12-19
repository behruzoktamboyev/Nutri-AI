import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../l10n/generated/app_localizations.dart';

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details,
    this.isNetwork = false,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Object? details;
  final bool isNetwork;

  bool get isUnauthorized => statusCode == 401 || code == 'UNAUTHORIZED';
  bool get isInviteRequired => code == 'INVITE_REQUIRED';
  bool get isPremiumRequired => code == 'PREMIUM_REQUIRED';
  bool get isForbiddenRole => code == 'FORBIDDEN_ROLE' || statusCode == 403;
  bool get isNotFound => statusCode == 404 || code == 'NOT_FOUND';

  String displayMessage(AppLocalizations l10n) {
    if (isNetwork) return l10n.networkError;
    if (isInviteRequired) return l10n.inviteRequired;
    if (isUnauthorized) return l10n.sessionExpired;
    if (isForbiddenRole) return l10n.forbiddenRole;
    if (message.trim().isNotEmpty) return message;
    return l10n.errorGeneric;
  }

  @override
  String toString() => 'ApiException($statusCode/$code): $message';
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.tokenProvider,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final Future<String?> Function() tokenProvider;
  final http.Client _http;

  static const Duration _timeout = Duration(seconds: 20);

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    bool authenticated = true,
  }) {
    return _send(
      'GET',
      path,
      query: query,
      authenticated: authenticated,
    );
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      'POST',
      path,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      'PUT',
      path,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      'PATCH',
      path,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> delete(
    String path, {
    bool authenticated = true,
    bool expectEmpty = true,
  }) async {
    final result = await _send(
      'DELETE',
      path,
      authenticated: authenticated,
    );
    if (expectEmpty && result == null) return null;
    return result;
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    bool authenticated = true,
  }) async {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$base$normalizedPath').replace(
      queryParameters: query
          ?.where((_, value) => value != null)
          .map((key, value) {
            if (value is Iterable) {
              return MapEntry(key, value.map((e) => e.toString()).toList());
            }
            return MapEntry(key, value.toString());
          }),
    );

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=utf-8',
    };

    if (authenticated) {
      final token = await tokenProvider();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    http.Response response;
    try {
      final encodedBody = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'GET':
          response = await _http.get(uri, headers: headers).timeout(_timeout);
        case 'POST':
          response = await _http
              .post(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        case 'PUT':
          response = await _http
              .put(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        case 'PATCH':
          response = await _http
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        case 'DELETE':
          response = await _http
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        default:
          throw ArgumentError('Unsupported method $method');
      }
    } on TimeoutException catch (error) {
      throw ApiException(
        code: 'NETWORK_TIMEOUT',
        message: error.toString(),
        isNetwork: true,
      );
    } on http.ClientException catch (error) {
      throw ApiException(
        code: 'NETWORK_ERROR',
        message: error.message,
        isNetwork: true,
      );
    } catch (error) {
      if (error is ApiException) rethrow;
      throw ApiException(
        code: 'NETWORK_ERROR',
        message: error.toString(),
        isNetwork: true,
      );
    }

    final decoded = _decodeBody(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    throw _mapError(response.statusCode, decoded, response.body);
  }

  dynamic _decodeBody(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    final text = utf8.decode(response.bodyBytes);
    if (text.trim().isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      return text;
    }
  }

  ApiException _mapError(int status, dynamic decoded, String rawBody) {
    if (decoded is Map<String, dynamic>) {
      final errorCode = decoded['error_code'];
      if (errorCode is String) {
        return ApiException(
          code: errorCode,
          message: (decoded['message'] ?? '').toString(),
          statusCode: status,
          details: decoded['details'],
        );
      }

      final detail = decoded['detail'];
      if (detail is List) {
        final messages = detail
            .whereType<Map>()
            .map((item) {
              final loc = item['loc'];
              final msg = item['msg'];
              final field = loc is List && loc.isNotEmpty
                  ? loc.last.toString()
                  : '';
              return field.isEmpty ? '$msg' : '$field: $msg';
            })
            .join('; ');
        return ApiException(
          code: 'VALIDATION_ERROR',
          message: messages,
          statusCode: status,
          details: detail,
        );
      }
      if (detail is String) {
        return ApiException(
          code: 'VALIDATION_ERROR',
          message: detail,
          statusCode: status,
          details: decoded,
        );
      }
    }

    final fallbackMessage =
        rawBody.length > 280 ? rawBody.substring(0, 280) : rawBody;
    final code = switch (status) {
      400 => 'VALIDATION_ERROR',
      401 => 'UNAUTHORIZED',
      403 => 'FORBIDDEN_ROLE',
      404 => 'NOT_FOUND',
      409 => 'CONFLICT',
      _ => 'INTERNAL_ERROR',
    };
    return ApiException(
      code: code,
      message: fallbackMessage,
      statusCode: status,
    );
  }
}
