import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

typedef TokenProvider = Future<String?> Function();

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.details,
  });

  final int? statusCode;
  final String message;
  final Object? details;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isServiceUnavailable => statusCode == 503;

  @override
  String toString() {
    if (statusCode != null) {
      return 'ApiException($statusCode): $message';
    }
    return 'ApiException: $message';
  }
}

class ApiClient {
  ApiClient({
    this.baseUrl = defaultBaseUrl,
    this.tokenProvider,
    this.timeout = const Duration(seconds: 20),
    this.transferTimeout = const Duration(seconds: 60),
    http.Client? httpClient,
  })  : _client = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  static const String defaultBaseUrl = 'https://foggo-api.foggo-ai.workers.dev';

  final String baseUrl;
  final TokenProvider? tokenProvider;
  final Duration timeout;
  final Duration transferTimeout;

  final http.Client _client;
  final bool _ownsClient;
  bool _disposed = false;

  Future<dynamic> getJson(String path) async {
    _ensureNotDisposed();
    final uri = _buildUri(path);
    final headers = await _buildHeaders(acceptJson: true);

    final response = await _runRequest(
      () => _client.get(uri, headers: headers).timeout(timeout),
    );
    return _handleJsonResponse(response);
  }

  Future<dynamic> postJson(String path, Object? body) async {
    _ensureNotDisposed();
    final uri = _buildUri(path);
    final headers = await _buildHeaders(
      acceptJson: true,
      contentTypeJson: true,
    );

    final encodedBody = body == null ? null : jsonEncode(body);
    final response = await _runRequest(
      () => _client
          .post(uri, headers: headers, body: encodedBody)
          .timeout(timeout),
    );
    return _handleJsonResponse(response);
  }

  Future<dynamic> deleteJson(String path) async {
    _ensureNotDisposed();
    final uri = _buildUri(path);
    final headers = await _buildHeaders(acceptJson: true);

    final response = await _runRequest(
      () => _client.delete(uri, headers: headers).timeout(timeout),
    );
    return _handleJsonResponse(response);
  }

  Future<dynamic> uploadBytes(
    String path,
    Uint8List bytes,
    String filename, {
    Map<String, String> fields = const {},
  }) async {
    _ensureNotDisposed();
    final uri = _buildUri(path);
    final headers = await _buildHeaders(acceptJson: true);

    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll(headers)
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename,
        ),
      );

    final streamedResponse = await _runRequest(
      () => _client.send(request).timeout(transferTimeout),
    );
    final response = await _runRequest(
      () => http.Response.fromStream(streamedResponse).timeout(transferTimeout),
    );
    return _handleJsonResponse(response);
  }

  Future<Uint8List> downloadBytes(String path) async {
    _ensureNotDisposed();
    final uri = _buildUri(path);
    final headers = await _buildHeaders(acceptJson: false);

    final response = await _runRequest(
      () => _client.get(uri, headers: headers).timeout(transferTimeout),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _buildHttpException(response);
    }

    return response.bodyBytes;
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    if (_ownsClient) {
      _client.close();
    }
  }

  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError('ApiClient has already been disposed.');
    }
  }

  Uri _buildUri(String path) {
    final trimmedPath = path.trim();
    if (trimmedPath.startsWith('http://') ||
        trimmedPath.startsWith('https://')) {
      return Uri.parse(trimmedPath);
    }

    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalizedPath =
        trimmedPath.startsWith('/') ? trimmedPath : '/$trimmedPath';
    return Uri.parse('$normalizedBase$normalizedPath');
  }

  Future<Map<String, String>> _buildHeaders({
    required bool acceptJson,
    bool contentTypeJson = false,
  }) async {
    final headers = <String, String>{};
    if (acceptJson) {
      headers['Accept'] = 'application/json';
    }
    if (contentTypeJson) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
    }

    if (tokenProvider != null) {
      final token = (await tokenProvider!.call())?.trim();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  Future<T> _runRequest<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiException {
      rethrow;
    } on TimeoutException catch (error) {
      throw ApiException(
        message: 'The request timed out. Please try again.',
        details: error,
      );
    } on http.ClientException catch (error) {
      throw ApiException(
        message: 'Unable to reach the server. Check your connection and try again.',
        details: error,
      );
    } catch (error) {
      throw ApiException(
        message: 'An unexpected network error occurred.',
        details: error,
      );
    }
  }

  dynamic _handleJsonResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _buildHttpException(response);
    }

    if (response.statusCode == 204 || response.bodyBytes.isEmpty) {
      return null;
    }

    final bodyText = _decodeBody(response);
    if (bodyText.trim().isEmpty) {
      return null;
    }

    try {
      return jsonDecode(bodyText);
    } on FormatException catch (error) {
      throw ApiException(
        statusCode: response.statusCode,
        message: 'Received an invalid JSON response from the server.',
        details: error,
      );
    }
  }

  ApiException _buildHttpException(http.Response response) {
    final statusCode = response.statusCode;
    final bodyText = _decodeBody(response);
    final parsed = _tryDecodeJson(bodyText);

    final serverMessage = _extractReadableMessage(parsed);
    final message = serverMessage ?? _defaultMessageForStatus(statusCode);

    return ApiException(
      statusCode: statusCode,
      message: message,
      details: parsed ?? (bodyText.isNotEmpty ? bodyText : null),
    );
  }

  String _decodeBody(http.Response response) {
    if (response.bodyBytes.isEmpty) {
      return '';
    }
    try {
      return utf8.decode(response.bodyBytes, allowMalformed: true);
    } catch (_) {
      return response.body;
    }
  }

  dynamic _tryDecodeJson(String source) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(trimmed);
    } on FormatException {
      return null;
    }
  }

  String? _extractReadableMessage(dynamic parsed) {
    if (parsed is Map) {
      for (final key in const ['message', 'error', 'detail', 'title']) {
        final value = parsed[key];
        if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
        if (value is Map) {
          final nested = value['message'];
          if (nested is String && nested.trim().isNotEmpty) {
            return nested.trim();
          }
        }
      }
    }
    return null;
  }

  String _defaultMessageForStatus(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'The request was invalid.';
      case 401:
        return 'Authentication required. Please sign in to continue.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 409:
        return 'The request conflicted with the current server state.';
      case 413:
        return 'The uploaded file is too large.';
      case 429:
        return 'Too many requests. Please wait and try again.';
      case 503:
        return 'The service is temporarily unavailable.';
      default:
        if (statusCode >= 500) {
          return 'The server encountered an error (HTTP $statusCode).';
        }
        return 'Request failed with status HTTP $statusCode.';
    }
  }
}