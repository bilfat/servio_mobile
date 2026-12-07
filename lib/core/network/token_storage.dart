import 'package:shared_preferences/shared_preferences.dart';

/// Persists the active SERVIO Bearer session token in [SharedPreferences].
class TokenStorage {
  TokenStorage({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String tokenKey = 'servio_auth_bearer_token';

  final Future<SharedPreferences> Function() _prefsProvider;

  /// Reads the stored Bearer token, or `null` when absent or blank.
  Future<String?> readToken() async {
    final prefs = await _prefsProvider();
    final token = prefs.getString(tokenKey)?.trim();
    if (token == null || token.isEmpty) {
      return null;
    }
    return token;
  }

  /// Stores [token] in persistent preferences, clearing it if blank.
  Future<void> saveToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      await clearToken();
      return;
    }
    final prefs = await _prefsProvider();
    await prefs.setString(tokenKey, trimmed);
  }

  /// Removes the persisted Bearer token.
  Future<void> clearToken() async {
    final prefs = await _prefsProvider();
    await prefs.remove(tokenKey);
  }
}
