import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';
import 'token_storage.dart';

/// Shared HTTP client that injects SERVIO Bearer auth, headers, and error mapping.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    FutureOr<void> Function()? onUnauthorized,
    FutureOr<void> Function(Uri uri)? onUnauthorizedUri,
    Duration timeout = const Duration(seconds: 20),
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsClient = httpClient == null,
       _tokenStorage = tokenStorage ?? TokenStorage(),
       _onUnauthorized = onUnauthorized,
       _onUnauthorizedUri = onUnauthorizedUri,
       _timeout = timeout;

  final http.Client _httpClient;
  final bool _ownsClient;
  final TokenStorage _tokenStorage;
  final FutureOr<void> Function()? _onUnauthorized;
  final FutureOr<void> Function(Uri uri)? _onUnauthorizedUri;
  final Duration _timeout;

  /// Sends an HTTP `GET` request with optional [queryParameters].
  Future<Map<String, dynamic>> get(
    String url, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) {
    final uri = _buildUri(url, queryParameters: queryParameters);
    return _sendJson(
      method: 'GET',
      uri: uri,
      authenticated: authenticated,
    );
  }

  /// Sends an HTTP `POST` request with an optional JSON [body] and [idempotencyKey].
  Future<Map<String, dynamic>> post(
    String url, {
    Object? body,
    bool authenticated = true,
    String? idempotencyKey,
  }) {
    return _sendJson(
      method: 'POST',
      uri: _buildUri(url),
      body: body,
      authenticated: authenticated,
      idempotencyKey: idempotencyKey,
    );
  }

  /// Sends an HTTP `PATCH` request with an optional JSON [body] and [idempotencyKey].
  Future<Map<String, dynamic>> patch(
    String url, {
    Object? body,
    bool authenticated = true,
    String? idempotencyKey,
  }) {
    return _sendJson(
      method: 'PATCH',
      uri: _buildUri(url),
      body: body,
      authenticated: authenticated,
      idempotencyKey: idempotencyKey,
    );
  }

  /// Sends an HTTP `PUT` request with an optional JSON [body] and [idempotencyKey].
  Future<Map<String, dynamic>> put(
    String url, {
    Object? body,
    bool authenticated = true,
    String? idempotencyKey,
  }) {
    return _sendJson(
      method: 'PUT',
      uri: _buildUri(url),
      body: body,
      authenticated: authenticated,
      idempotencyKey: idempotencyKey,
    );
  }

  /// Sends an HTTP `DELETE` request with an optional JSON [body] and [idempotencyKey].
  Future<Map<String, dynamic>> delete(
    String url, {
    Object? body,
    bool authenticated = true,
    String? idempotencyKey,
  }) {
    return _sendJson(
      method: 'DELETE',
      uri: _buildUri(url),
      body: body,
      authenticated: authenticated,
      idempotencyKey: idempotencyKey,
    );
  }

  /// Sends a `multipart/form-data` `POST` request with [fields] and an optional file.
  Future<Map<String, dynamic>> multipartPost(
    String url, {
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    List<int>? fileBytes,
    String? fileName,
    bool authenticated = true,
    String? idempotencyKey,
  }) async {
    final uri = _buildUri(url);
    final headers = await _buildHeaders(
      authenticated: authenticated,
      includeJsonContentType: false,
      idempotencyKey: idempotencyKey,
    );

    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll(headers)
      ..fields.addAll(fields);

    if (fileField != null && fileField.isNotEmpty) {
      if (fileBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            fileField,
            fileBytes,
            filename: fileName ?? 'upload.bin',
          ),
        );
      } else if (filePath != null && filePath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath(
            fileField,
            filePath,
            filename: fileName,
          ),
        );
      }
    }

    final response = await _sendAndRead(request);
    return _handleResponse(
      response,
      authenticated: authenticated,
      requestUri: request.url,
    );
  }

  /// Closes the underlying HTTP client when owned by this instance.
  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  Future<Map<String, dynamic>> _sendJson({
    required String method,
    required Uri uri,
    Object? body,
    required bool authenticated,
    String? idempotencyKey,
  }) async {
    final includeContentType = body != null || method != 'GET';
    final headers = await _buildHeaders(
      authenticated: authenticated,
      includeJsonContentType: includeContentType,
      idempotencyKey: idempotencyKey,
    );

    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) {
      request.body = body is String ? body : jsonEncode(body);
    }

    final response = await _sendAndRead(request);
    return _handleResponse(
      response,
      authenticated: authenticated,
      requestUri: uri,
    );
  }

  Uri _buildUri(String url, {Map<String, String>? queryParameters}) {
    final uri = Uri.parse(url);
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        ...queryParameters,
      },
    );
  }

  Future<Map<String, String>> _buildHeaders({
    required bool authenticated,
    required bool includeJsonContentType,
    String? idempotencyKey,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
    };

    if (includeJsonContentType) {
      headers['Content-Type'] = 'application/json';
    }

    if (authenticated) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey.trim();
    }

    return headers;
  }

  Future<http.Response> _sendAndRead(http.BaseRequest request) async {
    try {
      return await () async {
        final streamed = await _httpClient.send(request);
        return http.Response.fromStream(streamed);
      }().timeout(_timeout);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException.network(
        'Koneksi ke server melebihi batas waktu. Silakan coba lagi.',
        code: 'NETWORK_TIMEOUT',
      );
    } on http.ClientException catch (error) {
      throw ApiException.network(
        'Gagal berkomunikasi dengan server: ${error.message}',
        code: 'NETWORK_CLIENT_ERROR',
      );
    } catch (error) {
      if (error.runtimeType.toString().contains('SocketException')) {
        throw ApiException.network(
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
          code: 'NETWORK_UNREACHABLE',
        );
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _handleResponse(
    http.Response response, {
    required bool authenticated,
    Uri? requestUri,
  }) async {
    if (response.statusCode == 401 && authenticated) {
      await _onUnauthorized?.call();
      if (_onUnauthorizedUri != null) {
        await _onUnauthorizedUri(requestUri ?? response.request?.url ?? Uri());
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException.fromResponse(response.statusCode, response.body);
    }

    if (response.body.trim().isEmpty) {
      return const <String, dynamic>{};
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is List) {
        return <String, dynamic>{'items': decoded};
      }
      return <String, dynamic>{'data': decoded};
    } on FormatException {
      throw ApiException(
        statusCode: response.statusCode,
        code: 'INVALID_JSON_RESPONSE',
        message: 'Format respons server tidak valid.',
      );
    }
  }
}
