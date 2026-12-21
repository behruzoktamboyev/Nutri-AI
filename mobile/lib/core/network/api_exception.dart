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
    this.responseBody,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Object? details;
  final bool isNetwork;
  final String? responseBody;

  bool get isUnauthorized => statusCode == 401 || code == 'UNAUTHORIZED';
  bool get isInviteRequired => code == 'INVITE_REQUIRED';
  bool get isPremiumRequired => code == 'PREMIUM_REQUIRED';
  bool get isForbiddenRole => code == 'FORBIDDEN_ROLE' || statusCode == 403;
  bool get isNotFound => statusCode == 404 || code == 'NOT_FOUND';
  bool get isTimeout => code == 'NETWORK_TIMEOUT';
  bool get isRateLimited => statusCode == 429;
  bool get isServerError => (statusCode ?? 0) >= 500;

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
    this.onUnauthorized,
    this.appClientKey = '',
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final Future<String?> Function() tokenProvider;
  final Future<void> Function()? onUnauthorized;
  final String appClientKey;
  final http.Client _http;

  static const Duration _getTimeout = Duration(seconds: 15);
  static const Duration _writeTimeout = Duration(seconds: 45);
  final Map<String, Future<dynamic>> _inFlightGets = {};

  Uri _buildUri(String path, [Map<String, dynamic>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final queryParameters = <String, dynamic>{};
    query?.forEach((key, value) {
      if (value == null) return;
      if (value is Iterable) {
        queryParameters[key] = value.map((e) => e.toString()).toList();
      } else {
        queryParameters[key] = value.toString();
      }
    });
    return Uri.parse('$base$normalizedPath').replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    bool authenticated = true,
  }) {
    final key =
        'GET:${authenticated ? 1 : 0}:${_buildUri(path, query).toString()}';
    final existing = _inFlightGets[key];
    if (existing != null) return existing;
    final future = _send(
      'GET',
      path,
      query: query,
      authenticated: authenticated,
      timeout: _getTimeout,
    );
    _inFlightGets[key] = future;
    unawaited(
      future.then<void>(
        (_) => _inFlightGets.remove(key),
        onError: (Object _, StackTrace __) => _inFlightGets.remove(key),
      ),
    );
    return future;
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

  Future<dynamic> multipartPost(
    String path, {
    required String fieldName,
    required String filePath,
    Map<String, String>? fields,
    bool authenticated = true,
  }) async {
    final uri = _buildUri(path);
    final request = http.MultipartRequest('POST', uri);
    request.headers['Accept'] = 'application/json';
    if (appClientKey.isNotEmpty) {
      request.headers['X-App-Client-Key'] = appClientKey;
    }

    if (authenticated) {
      final token = await tokenProvider();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
    }

    if (fields != null) {
      request.fields.addAll(fields);
    }
    request.files.add(await http.MultipartFile.fromPath(fieldName, filePath));

    http.Response response;
    try {
      final streamed = await _http.send(request).timeout(_writeTimeout);
      response = await http.Response.fromStream(streamed);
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
    if (response.statusCode == 401 && authenticated && onUnauthorized != null) {
      await onUnauthorized!();
    }
    throw _mapError(response.statusCode, decoded, response.body);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    bool authenticated = true,
    Duration? timeout,
  }) async {
    final uri = _buildUri(path, query);
    final effectiveTimeout = timeout ?? _writeTimeout;
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=utf-8',
      if (appClientKey.isNotEmpty) 'X-App-Client-Key': appClientKey,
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
          response =
              await _http.get(uri, headers: headers).timeout(effectiveTimeout);
        case 'POST':
          response = await _http
              .post(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        case 'PUT':
          response = await _http
              .put(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        case 'PATCH':
          response = await _http
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
        case 'DELETE':
          response = await _http
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(effectiveTimeout);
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

    if (response.statusCode == 401 && authenticated && onUnauthorized != null) {
      await onUnauthorized!();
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
    final truncatedBody =
        rawBody.length > 240 ? rawBody.substring(0, 240) : rawBody;
    if (decoded is Map<String, dynamic>) {
      final errorCode = decoded['error_code'];
      if (errorCode is String) {
        return ApiException(
          code: errorCode,
          message: (decoded['message'] ?? '').toString(),
          statusCode: status,
          details: decoded['details'],
          responseBody: truncatedBody,
        );
      }

      final detail = decoded['detail'];
      if (detail is List) {
        final messages = detail.whereType<Map>().map((item) {
          final loc = item['loc'];
          final msg = item['msg'];
          final field =
              loc is List && loc.isNotEmpty ? loc.last.toString() : '';
          return field.isEmpty ? '$msg' : '$field: $msg';
        }).join('; ');
        return ApiException(
          code: 'VALIDATION_ERROR',
          message: messages,
          statusCode: status,
          details: detail,
          responseBody: truncatedBody,
        );
      }
      if (detail is String) {
        return ApiException(
          code: 'VALIDATION_ERROR',
          message: detail,
          statusCode: status,
          details: decoded,
          responseBody: truncatedBody,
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
      responseBody: truncatedBody,
    );
  }
}
