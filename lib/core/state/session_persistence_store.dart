import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/features/auth/models/app_user.dart';

/// Persisted registration snapshot retained across OTP verification and app restarts.
class PendingCustomerRegistration {
  const PendingCustomerRegistration({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.createdAtMs,
    this.challengeId,
  });

  final String fullName;
  final String email;
  final String phone;
  final String password;
  final int createdAtMs;
  final String? challengeId;

  PendingCustomerRegistration copyWith({String? challengeId}) {
    return PendingCustomerRegistration(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      createdAtMs: createdAtMs,
      challengeId: challengeId ?? this.challengeId,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'password': password,
    'createdAtMs': createdAtMs,
    if (challengeId != null) 'challengeId': challengeId,
  };

  static PendingCustomerRegistration? fromJson(Map<String, dynamic> json) {
    final fullName = json['fullName'];
    final email = json['email'];
    final phone = json['phone'];
    final password = json['password'];
    final createdAtMs = json['createdAtMs'];
    if (fullName is! String ||
        email is! String ||
        phone is! String ||
        password is! String ||
        createdAtMs is! int) {
      return null;
    }
    return PendingCustomerRegistration(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      createdAtMs: createdAtMs,
      challengeId: json['challengeId'] as String?,
    );
  }
}

/// Manages `SharedPreferences` persistence for onboarding, cached user, and pending OTP state.
class SessionPersistenceStore {
  const SessionPersistenceStore();

  static const String onboardingKey = 'servio_has_seen_onboarding';
  static const String sessionUserKey = 'servio_active_session_user';
  static const String sessionRoleKey = 'servio_active_session_role';
  static const String pendingRegKey = 'servio_pending_registration';
  static const int otpTtlMs = 3600 * 1000;

  Future<bool> readHasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(onboardingKey) ?? false;
  }

  Future<void> markOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(onboardingKey, true);
  }

  Future<AppUser?> readCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final rawUser = prefs.getString(sessionUserKey);
    if (rawUser == null || rawUser.isEmpty) return null;
    try {
      final decoded = jsonDecode(rawUser);
      if (decoded is Map<String, dynamic>) {
        final parsed = AppUser.fromJson(decoded);
        if (parsed != null && parsed.role != ServioRole.guest) {
          return parsed;
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> saveUser(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(sessionUserKey, jsonEncode(user.toJson()));
    await prefs.setString(sessionRoleKey, user.role.name);
  }

  Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(sessionUserKey);
    await prefs.remove(sessionRoleKey);
  }

  Future<PendingCustomerRegistration?> readPendingRegistration() async {
    final prefs = await SharedPreferences.getInstance();
    final rawPending = prefs.getString(pendingRegKey);
    if (rawPending == null || rawPending.isEmpty) return null;
    try {
      final decoded = jsonDecode(rawPending);
      if (decoded is Map<String, dynamic>) {
        final pending = PendingCustomerRegistration.fromJson(decoded);
        if (pending != null &&
            DateTime.now().millisecondsSinceEpoch - pending.createdAtMs <=
                otpTtlMs) {
          return pending;
        }
        await prefs.remove(pendingRegKey);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> savePendingRegistration(
    PendingCustomerRegistration pending,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(pendingRegKey, jsonEncode(pending.toJson()));
  }

  Future<void> clearPendingRegistration() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(pendingRegKey);
  }

  /// Merges remote profile fields with locally preserved role, NIK, and UI metadata.
  static AppUser mergeRemoteUser(
    AppUser remote,
    AppUser local, {
    String? avatarLabel,
    bool clearAvatarLabel = false,
  }) {
    return remote.copyWith(
      role: local.role,
      employeeId: remote.employeeId ?? local.employeeId,
      organizationName: remote.organizationName ?? local.organizationName,
      loyaltyTier: remote.loyaltyTier ?? local.loyaltyTier,
      nik: remote.nik ?? local.nik,
      avatarLabel: avatarLabel ?? local.avatarLabel,
      clearAvatarLabel: clearAvatarLabel,
      googleLinked: local.googleLinked,
    );
  }
}
