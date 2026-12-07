import 'package:flutter/foundation.dart';

/// Runtime base URL configuration for SERVIO microservices.
///
/// Uses `10.0.2.2` on Android emulators and `127.0.0.1` on Web/Desktop by
/// default, with `--dart-define=SERVIO_HOST=...` and per-service URL overrides.
class ApiConfig {
  const ApiConfig._();

  static const String _envHost = String.fromEnvironment(
    'SERVIO_HOST',
    defaultValue: '',
  );

  static const String _envIdentityUrl = String.fromEnvironment(
    'SERVIO_IDENTITY_URL',
    defaultValue: '',
  );
  static const String _envCategoryUrl = String.fromEnvironment(
    'SERVIO_CATEGORY_URL',
    defaultValue: '',
  );
  static const String _envProductUrl = String.fromEnvironment(
    'SERVIO_PRODUCT_URL',
    defaultValue: '',
  );
  static const String _envServiceUrl = String.fromEnvironment(
    'SERVIO_SERVICE_URL',
    defaultValue: '',
  );
  static const String _envOrderBarangUrl = String.fromEnvironment(
    'SERVIO_ORDER_BARANG_URL',
    defaultValue: '',
  );
  static const String _envFinanceUrl = String.fromEnvironment(
    'SERVIO_FINANCE_URL',
    defaultValue: '',
  );
  static const String _envOrderJasaUrl = String.fromEnvironment(
    'SERVIO_ORDER_JASA_URL',
    defaultValue: '',
  );
  static const String _envAfterSalesUrl = String.fromEnvironment(
    'SERVIO_AFTER_SALES_URL',
    defaultValue: '',
  );
  static const String _envChatUrl = String.fromEnvironment(
    'SERVIO_CHAT_URL',
    defaultValue: '',
  );
  static const String _envNotificationUrl = String.fromEnvironment(
    'SERVIO_NOTIFICATION_URL',
    defaultValue: '',
  );
  static const String _envWebUrl = String.fromEnvironment(
    'SERVIO_WEB_URL',
    defaultValue: '',
  );
  static const String _envAiUrl = String.fromEnvironment(
    'SERVIO_AI_URL',
    defaultValue: '',
  );
  static const String _envReverbWsUrl = String.fromEnvironment(
    'SERVIO_REVERB_WS_URL',
    defaultValue: '',
  );
  static const String _envReverbAppKey = String.fromEnvironment(
    'SERVIO_REVERB_APP_KEY',
    defaultValue: 'servio-chat-key-2026',
  );

  /// Default host resolved for the active runtime platform.
  static String get defaultHost => resolveHost(
    isWeb: kIsWeb,
    targetPlatform: defaultTargetPlatform,
    hostOverride: _envHost,
  );

  /// Resolves the backend host from platform flags and optional override.
  static String resolveHost({
    required bool isWeb,
    bool? isAndroid,
    TargetPlatform? targetPlatform,
    String hostOverride = '',
  }) {
    final trimmedOverride = hostOverride.trim();
    if (trimmedOverride.isNotEmpty) {
      return trimmedOverride;
    }
    if (isWeb) {
      return '127.0.0.1';
    }
    final resolvedIsAndroid =
        isAndroid ?? (targetPlatform == TargetPlatform.android);
    if (resolvedIsAndroid) {
      return '10.0.2.2';
    }
    return '127.0.0.1';
  }

  /// Builds a versioned `/api/v1` base URL for a service port.
  static String buildBaseUrl(
    int port, {
    String? host,
    String overrideUrl = '',
  }) {
    final trimmedOverride = overrideUrl.trim();
    if (trimmedOverride.isNotEmpty) {
      return trimmedOverride.replaceFirst(RegExp(r'/+$'), '');
    }
    final resolvedHost = (host != null && host.trim().isNotEmpty)
        ? host.trim()
        : defaultHost;
    return 'http://$resolvedHost:$port/api/v1';
  }

  static String get identityBaseUrl =>
      buildBaseUrl(8001, overrideUrl: _envIdentityUrl);

  static String get categoryBaseUrl =>
      buildBaseUrl(8002, overrideUrl: _envCategoryUrl);

  static String get productBaseUrl =>
      buildBaseUrl(8003, overrideUrl: _envProductUrl);

  static String get serviceBaseUrl =>
      buildBaseUrl(8004, overrideUrl: _envServiceUrl);

  static String get orderBarangBaseUrl =>
      buildBaseUrl(8005, overrideUrl: _envOrderBarangUrl);

  static String get financeBaseUrl =>
      buildBaseUrl(8006, overrideUrl: _envFinanceUrl);

  static String get orderJasaBaseUrl =>
      buildBaseUrl(8007, overrideUrl: _envOrderJasaUrl);

  static String get afterSalesBaseUrl =>
      buildBaseUrl(8008, overrideUrl: _envAfterSalesUrl);

  static String get chatBaseUrl => buildBaseUrl(8009, overrideUrl: _envChatUrl);

  static String get notificationBaseUrl =>
      buildBaseUrl(8010, overrideUrl: _envNotificationUrl);

  static String get reverbWsUrl {
    final trimmedOverride = _envReverbWsUrl.trim();
    if (trimmedOverride.isNotEmpty) {
      return trimmedOverride;
    }
    return 'ws://$defaultHost:8089/app/$_envReverbAppKey?protocol=7&client=dart&version=1.0&flash=false';
  }

  static String get webBaseUrl {
    final trimmedOverride = _envWebUrl.trim();
    if (trimmedOverride.isNotEmpty) {
      return trimmedOverride.replaceFirst(RegExp(r'/+$'), '');
    }
    return 'http://$defaultHost:3000';
  }

  static String get aiBaseUrl {
    final trimmedOverride = _envAiUrl.trim();
    if (trimmedOverride.isNotEmpty) {
      return trimmedOverride.replaceFirst(RegExp(r'/+$'), '');
    }
    return '$webBaseUrl/api/ai';
  }

  /// Extracts the `scheme://host[:port]` origin from [baseUrl].
  static String resolveServiceOrigin(String baseUrl) {
    final trimmed = baseUrl.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return trimmed.replaceFirst(RegExp(r'/+$'), '');
    }
    final portSuffix = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$portSuffix';
  }

  /// Resolves relative `/api/...` or `/storage/...` paths against [baseUrl]'s origin
  /// while leaving `http://`, `https://`, and non-path asset keys untouched.
  static String? resolveMediaUrl(
    String? rawUrl, {
    required String baseUrl,
  }) {
    if (rawUrl == null) {
      return null;
    }
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      final origin = resolveServiceOrigin(baseUrl);
      return origin.isEmpty ? trimmed : '$origin$trimmed';
    }
    return trimmed;
  }
}
