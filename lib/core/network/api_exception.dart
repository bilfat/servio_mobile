import 'dart:convert';

/// Structured exception thrown when a SERVIO backend or network call fails.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.fieldErrors = const {},
    this.details = const {},
  });

  final int statusCode;
  final String code;
  final String message;
  final Map<String, List<String>> fieldErrors;
  final Map<String, dynamic> details;

  bool get isUnauthorized => statusCode == 401;
  bool get isNetworkError => statusCode == 0;

  /// Returns the first validation error for [field], if present.
  String? firstFieldError(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) {
      return null;
    }
    return errors.first;
  }

  /// Parses an HTTP error body (SERVIO envelope or standard JSON) into [ApiException].
  factory ApiException.fromResponse(int statusCode, String rawBody) {
    final fallbackCode = 'HTTP_$statusCode';
    final fallbackMessage = _defaultMessageForStatus(statusCode);

    if (rawBody.trim().isEmpty) {
      return ApiException(
        statusCode: statusCode,
        code: fallbackCode,
        message: fallbackMessage,
      );
    }

    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is! Map<String, dynamic>) {
        return ApiException(
          statusCode: statusCode,
          code: fallbackCode,
          message: fallbackMessage,
        );
      }

      final errorObj = decoded['error'] is Map<String, dynamic>
          ? decoded['error'] as Map<String, dynamic>
          : null;

      final parsedCode = _nonEmptyString(decoded['code']) ??
          _nonEmptyString(errorObj?['code']) ??
          fallbackCode;

      final parsedMessage = _nonEmptyString(decoded['message']) ??
          _nonEmptyString(errorObj?['message']) ??
          fallbackMessage;

      final rawFieldErrors = errorObj?['field_errors'] ??
          errorObj?['fieldErrors'] ??
          decoded['field_errors'] ??
          decoded['fieldErrors'] ??
          decoded['errors'];

      final rawDetails = errorObj?['details'] ?? decoded['details'];

      return ApiException(
        statusCode: statusCode,
        code: parsedCode,
        message: parsedMessage,
        fieldErrors: _parseFieldErrors(rawFieldErrors),
        details: rawDetails is Map<String, dynamic>
            ? Map<String, dynamic>.unmodifiable(rawDetails)
            : const {},
      );
    } catch (_) {
      return ApiException(
        statusCode: statusCode,
        code: fallbackCode,
        message: fallbackMessage,
      );
    }
  }

  /// Creates an exception representing a local transport, DNS, or timeout failure.
  factory ApiException.network(
    String message, {
    String code = 'NETWORK_ERROR',
  }) {
    return ApiException(
      statusCode: 0,
      code: code,
      message: message,
    );
  }

  static Map<String, List<String>> _parseFieldErrors(Object? raw) {
    if (raw is! Map) {
      return const {};
    }
    final parsed = <String, List<String>>{};
    raw.forEach((key, value) {
      final field = key.toString();
      if (value is List) {
        final messages = value
            .map((item) => item?.toString().trim() ?? '')
            .where((item) => item.isNotEmpty)
            .toList();
        if (messages.isNotEmpty) {
          parsed[field] = List<String>.unmodifiable(messages);
        }
      } else if (value is String && value.trim().isNotEmpty) {
        parsed[field] = List<String>.unmodifiable([value.trim()]);
      }
    });
    return Map<String, List<String>>.unmodifiable(parsed);
  }

  static String? _nonEmptyString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  static String _defaultMessageForStatus(int statusCode) {
    if (statusCode == 401) {
      return 'Sesi login Anda telah berakhir. Silakan masuk kembali.';
    }
    if (statusCode == 403) {
      return 'Anda tidak memiliki izin untuk melakukan tindakan ini.';
    }
    if (statusCode == 404) {
      return 'Data yang diminta tidak ditemukan.';
    }
    if (statusCode == 422) {
      return 'Data yang dikirim tidak valid.';
    }
    if (statusCode >= 500) {
      return 'Server sedang mengalami gangguan ($statusCode). Silakan coba lagi.';
    }
    return 'Permintaan gagal diproses ($statusCode).';
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}
