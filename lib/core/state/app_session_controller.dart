import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/utils/form_validators.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/models/worker_invitation_preview.dart';

/// Result returned by authentication, registration, and password reset actions.
class AuthActionResult {
  const AuthActionResult._({
    required this.isSuccess,
    this.message,
    this.role,
    this.user,
    this.requiresVerification = false,
  });

  const AuthActionResult.success({
    String? message,
    ServioRole? role,
    AppUser? user,
  }) : this._(
         isSuccess: true,
         message: message,
         role: role,
         user: user,
       );

  const AuthActionResult.failure(
    String message, {
    bool requiresVerification = false,
  }) : this._(
         isSuccess: false,
         message: message,
         requiresVerification: requiresVerification,
       );

  final bool isSuccess;
  final String? message;
  final ServioRole? role;
  final AppUser? user;
  final bool requiresVerification;
}

class _PendingCustomerRegistration {
  const _PendingCustomerRegistration({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.createdAtMs,
  });

  final String fullName;
  final String email;
  final String phone;
  final String password;
  final int createdAtMs;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'password': password,
    'createdAtMs': createdAtMs,
  };

  static _PendingCustomerRegistration? fromJson(Map<String, dynamic> json) {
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
    return _PendingCustomerRegistration(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      createdAtMs: createdAtMs,
    );
  }
}

/// Manages local session state, onboarding flag, and mock auth flows.
class AppSessionController extends ChangeNotifier {
  static const String onboardingStorageKey = 'servio_has_seen_onboarding';
  static const String sessionUserStorageKey = 'servio_active_session_user';
  static const String sessionRoleStorageKey = 'servio_active_session_role';
  static const String pendingRegStorageKey = 'servio_pending_registration';
  static const int _otpTtlMs = 3600 * 1000;

  final Map<String, MockAuthAccountRecord> _accounts =
      MockAuthUsers.createSeededAccounts();
  final Set<String> _usedInvitationTokens = <String>{};

  AppUser? _currentUser;
  bool _hasSeenOnboarding = false;
  bool _isInitialized = false;

  _PendingCustomerRegistration? _pendingRegistration;
  int _registrationResendCount = 0;

  String? _pendingResetEmail;
  bool _isResetOtpVerified = false;

  AppUser? get currentUser => _currentUser;
  ServioRole get currentRole => _currentUser?.role ?? ServioRole.guest;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get isInitialized => _isInitialized;
  bool get isGuest => currentRole == ServioRole.guest;
  bool get isCustomer => currentRole == ServioRole.customer;
  bool get isWorker => currentRole == ServioRole.worker;
  bool get isAuthenticated => currentRole != ServioRole.guest;
  String? get pendingRegistrationEmail => _pendingRegistration?.email;
  String? get pendingRegistrationPhone => _pendingRegistration?.phone;
  String? get pendingResetEmail => _pendingResetEmail;
  bool get isResetOtpVerified => _isResetOtpVerified;
  int get registrationResendCount => _registrationResendCount;
  String get demoOtpCode => MockAuthUsers.demoOtpCode;

  /// Loads persisted onboarding status and active session user from `SharedPreferences`.
  Future<void> loadInitialState() async {
    final prefs = await SharedPreferences.getInstance();
    _hasSeenOnboarding = prefs.getBool(onboardingStorageKey) ?? false;

    final rawUser = prefs.getString(sessionUserStorageKey);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawUser);
        if (decoded is Map<String, dynamic>) {
          final parsed = AppUser.fromJson(decoded);
          if (parsed != null && parsed.role != ServioRole.guest) {
            _currentUser = parsed;
          }
        }
      } catch (_) {
        _currentUser = null;
      }
    } else {
      _currentUser = null;
    }

    final rawPending = prefs.getString(pendingRegStorageKey);
    if (rawPending != null && rawPending.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPending);
        if (decoded is Map<String, dynamic>) {
          final pending = _PendingCustomerRegistration.fromJson(decoded);
          if (pending != null &&
              DateTime.now().millisecondsSinceEpoch - pending.createdAtMs <=
                  _otpTtlMs) {
            _pendingRegistration = pending;
          } else {
            await prefs.remove(pendingRegStorageKey);
          }
        }
      } catch (_) {
        _pendingRegistration = null;
      }
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Marks onboarding as completed and persists the flag locally.
  Future<void> markOnboardingSeen() async {
    _hasSeenOnboarding = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(onboardingStorageKey, true);
  }

  /// Clears any authenticated user and activates Guest browsing mode.
  Future<void> enterGuestMode() async {
    _currentUser = null;
    _clearPendingAuthFlows();
    notifyListeners();
    await _clearPersistedUser();
  }

  /// Authenticates a Customer or Worker against local mock credentials.
  Future<AuthActionResult> loginWithCredentials({
    required String email,
    required String password,
  }) async {
    final emailError = FormValidators.validateEmail(email);
    if (emailError != null) {
      return AuthActionResult.failure(emailError);
    }
    final passwordError = FormValidators.validateRequired(password, 'Kata sandi');
    if (passwordError != null) {
      return AuthActionResult.failure(passwordError);
    }

    final normalizedEmail = email.trim().toLowerCase();
    final record = _accounts[normalizedEmail];
    if (record == null || record.password != password) {
      return const AuthActionResult.failure('Email atau kata sandi tidak sesuai');
    }

    if (!record.user.isVerified) {
      return const AuthActionResult.failure(
        'Akun belum terverifikasi. Silakan selesaikan verifikasi OTP.',
        requiresVerification: true,
      );
    }

    await _activateUserSession(record.user);
    return AuthActionResult.success(
      role: record.user.role,
      user: record.user,
      message: 'Berhasil masuk sebagai ${record.user.name}',
    );
  }

  /// Simulates Google OAuth customer login with linked SSO metadata (`CUST-01`/`SCR-03`).
  Future<AuthActionResult> loginWithGoogleSimulation({
    String email = MockAuthUsers.demoCustomerEmail,
  }) async {
    final normalized = email.trim().toLowerCase();
    final existing = _accounts[normalized]?.user ?? MockAuthUsers.demoCustomer;
    final linked = existing.copyWith(googleLinked: true);
    if (_accounts.containsKey(normalized)) {
      _accounts[normalized] = _accounts[normalized]!.copyWith(user: linked);
    }
    await _activateUserSession(linked);
    return AuthActionResult.success(
      role: linked.role,
      user: linked,
      message: 'Berhasil masuk via Google sebagai ${linked.name}.',
    );
  }

  /// Toggles linked Google SSO metadata on the active authenticated account.
  Future<void> setGoogleSsoLinked(bool linked) async {
    final user = _currentUser;
    if (user == null || isGuest) return;
    final updated = user.copyWith(googleLinked: linked);
    final emailKey = updated.email.trim().toLowerCase();
    final existing = _accounts[emailKey];
    if (existing != null) {
      _accounts[emailKey] = existing.copyWith(user: updated);
    }
    await _activateUserSession(updated);
  }

  /// Activates a deterministic demo session for prototype role switching.
  Future<void> loginDemoRole(ServioRole role) async {
    switch (role) {
      case ServioRole.guest:
        await enterGuestMode();
      case ServioRole.customer:
        final customer =
            _accounts[MockAuthUsers.demoCustomerEmail]?.user ??
            MockAuthUsers.demoCustomer;
        await _activateUserSession(customer);
      case ServioRole.worker:
        final worker =
            _accounts[MockAuthUsers.demoWorkerEmail]?.user ??
            MockAuthUsers.demoWorker;
        await _activateUserSession(worker);
    }
  }

  /// Step 1 of Customer Opsi B registration: validates fields and queues OTP verification.
  Future<AuthActionResult> startCustomerRegistration({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final nameError = FormValidators.validateRequired(fullName, 'Nama lengkap');
    if (nameError != null) {
      return AuthActionResult.failure(nameError);
    }
    if (fullName.trim().length < 2) {
      return const AuthActionResult.failure('Nama lengkap minimal 2 karakter');
    }

    final emailError = FormValidators.validateEmail(email);
    if (emailError != null) {
      return AuthActionResult.failure(emailError);
    }

    final phoneError = FormValidators.validatePhone(phone);
    if (phoneError != null) {
      return AuthActionResult.failure(phoneError);
    }

    final passwordError = FormValidators.validatePassword(password);
    if (passwordError != null) {
      return AuthActionResult.failure(passwordError);
    }

    final normalizedEmail = email.trim().toLowerCase();
    final existing = _accounts[normalizedEmail];
    if (existing != null && existing.user.isVerified) {
      return const AuthActionResult.failure(
        'Email sudah terdaftar. Silakan masuk ke akun Anda.',
      );
    }

    final pending = _PendingCustomerRegistration(
      fullName: fullName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      password: password,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    _pendingRegistration = pending;
    _registrationResendCount = 0;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(pendingRegStorageKey, jsonEncode(pending.toJson()));

    return AuthActionResult.success(
      message: 'Kode OTP telah dikirim ke $normalizedEmail (berlaku 1 jam)',
    );
  }

  /// Step 2 of Customer Opsi B registration: verifies 6-digit OTP, saves optional KYC, & activates session.
  Future<AuthActionResult> verifyRegistrationOtp(
    String otp, {
    String? optionalNik,
    String? optionalKtpLabel,
    String? optionalKycAddress,
  }) async {
    final pending = _pendingRegistration;
    if (pending == null) {
      return const AuthActionResult.failure(
        'Sesi pendaftaran tidak ditemukan. Silakan isi data pendaftaran kembali.',
      );
    }

    final otpError = FormValidators.validateOtp(otp);
    if (otpError != null) {
      return AuthActionResult.failure(otpError);
    }

    if (otp.trim() != MockAuthUsers.demoOtpCode) {
      return const AuthActionResult.failure(
        'Kode OTP tidak valid. Gunakan 123456 untuk simulasi.',
      );
    }

    final cleanNik = optionalNik?.trim();
    if (cleanNik != null && cleanNik.isNotEmpty) {
      final nikErr = FormValidators.validateNik(cleanNik);
      if (nikErr != null) return AuthActionResult.failure(nikErr);
    }

    final newUser = AppUser(
      id: 'usr-cust-${DateTime.now().millisecondsSinceEpoch}',
      name: pending.fullName,
      email: pending.email,
      phone: pending.phone,
      role: ServioRole.customer,
      isVerified: true,
      loyaltyTier: 'Bronze',
      nik: (cleanNik == null || cleanNik.isEmpty) ? null : cleanNik,
      ktpFileLabel: optionalKtpLabel?.trim().isEmpty == true
          ? null
          : optionalKtpLabel?.trim(),
      kycAddress: optionalKycAddress?.trim().isEmpty == true
          ? null
          : optionalKycAddress?.trim(),
    );

    _accounts[pending.email] = MockAuthAccountRecord(
      user: newUser,
      password: pending.password,
    );
    _pendingRegistration = null;
    _registrationResendCount = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(pendingRegStorageKey);

    await _activateUserSession(newUser);
    return AuthActionResult.success(
      role: ServioRole.customer,
      user: newUser,
      message: 'Pendaftaran berhasil! Selamat datang di Servio.',
    );
  }

  /// Simulates resending the 6-digit registration OTP code.
  Future<void> resendRegistrationOtp() async {
    if (_pendingRegistration == null) return;
    _registrationResendCount += 1;
    notifyListeners();
  }

  /// Extracts and previews a mock Worker invitation from a full URL or token string.
  WorkerInvitationPreview? previewWorkerInvitation(String rawToken) {
    final record = MockAuthUsers.findInvitation(rawToken);
    if (record == null) return null;
    if (_usedInvitationTokens.contains(record.preview.token)) {
      return null;
    }
    return record.preview;
  }

  /// Activates an invited Worker account after validating profile fields and SOP agreement.
  Future<AuthActionResult> completeWorkerInvitation({
    required String token,
    required String password,
    required String displayName,
    required String phone,
    required String gender,
    required String birthDate,
    required bool sopAgreed,
  }) async {
    final record = MockAuthUsers.findInvitation(token);
    if (record == null) {
      return const AuthActionResult.failure(
        'Token undangan tidak valid atau sudah kedaluwarsa.',
      );
    }
    if (_usedInvitationTokens.contains(record.preview.token)) {
      return const AuthActionResult.failure(
        'Undangan ini sudah pernah digunakan.',
      );
    }

    final isStaff = record.preview.isStaff;

    final passwordError = FormValidators.validatePassword(password);
    if (passwordError != null) {
      return AuthActionResult.failure(passwordError);
    }

    if (isStaff) {
      final staffUser = AppUser(
        id: 'usr-stf-${DateTime.now().millisecondsSinceEpoch}',
        name: displayName.trim().isEmpty
            ? record.preview.workerName
            : displayName.trim(),
        email: record.email,
        phone: phone.trim().isEmpty ? record.preview.phone : phone.trim(),
        role: ServioRole.worker,
        isVerified: true,
        employeeId: record.preview.employeeId,
        organizationName: record.preview.organizationName,
      );
      _accounts[record.email] = MockAuthAccountRecord(
        user: staffUser,
        password: password,
      );
      _usedInvitationTokens.add(record.preview.token);
      notifyListeners();
      return AuthActionResult.success(
        role: ServioRole.worker,
        user: staffUser,
        message: 'Akun Staf Berhasil Diaktifkan!',
      );
    }

    final nameError = FormValidators.validateRequired(
      displayName,
      'Nama lengkap sesuai KTP',
    );
    if (nameError != null) {
      return AuthActionResult.failure(nameError);
    }

    final effectivePhone = phone.trim().isEmpty
        ? record.preview.phone
        : phone.trim();
    final phoneError = FormValidators.validatePhone(effectivePhone);
    if (phoneError != null) {
      return AuthActionResult.failure(phoneError);
    }

    if (gender != 'LAKI_LAKI' && gender != 'PEREMPUAN') {
      return const AuthActionResult.failure('Jenis kelamin tidak valid');
    }

    final birthDateError = FormValidators.validateRequired(
      birthDate,
      'Tanggal lahir',
    );
    if (birthDateError != null) {
      return AuthActionResult.failure(birthDateError);
    }

    if (!sopAgreed) {
      return const AuthActionResult.failure(
        'Anda wajib menyetujui SOP Kerja & Etika Layanan SERVIO.',
      );
    }

    final workerUser = AppUser(
      id: 'usr-wrk-${DateTime.now().millisecondsSinceEpoch}',
      name: displayName.trim(),
      email: record.email,
      phone: effectivePhone,
      role: ServioRole.worker,
      isVerified: true,
      employeeId: record.preview.employeeId,
      organizationName: record.preview.organizationName,
      gender: gender,
      birthDate: birthDate.trim(),
    );

    _accounts[record.email] = MockAuthAccountRecord(
      user: workerUser,
      password: password,
    );
    _usedInvitationTokens.add(record.preview.token);

    await _activateUserSession(workerUser);
    return AuthActionResult.success(
      role: ServioRole.worker,
      user: workerUser,
      message: 'Akun Teknisi Berhasil Diaktifkan!',
    );
  }

  /// Quick invitation acceptance for `/worker/activate` mirroring Web `worker/activate`.
  Future<AuthActionResult> acceptWorkerQuickActivation({
    required String token,
    required String password,
    required String confirmPassword,
  }) async {
    final record = MockAuthUsers.findInvitation(token);
    if (record == null) {
      return const AuthActionResult.failure(
        'Token undangan tidak ditemukan atau tidak valid.',
      );
    }
    if (_usedInvitationTokens.contains(record.preview.token)) {
      return const AuthActionResult.failure(
        'Undangan ini sudah pernah digunakan.',
      );
    }
    final passwordError = FormValidators.validatePassword(password);
    if (passwordError != null) {
      return AuthActionResult.failure(passwordError);
    }
    if (password != confirmPassword) {
      return const AuthActionResult.failure('Konfirmasi password tidak cocok.');
    }

    final activatedUser = AppUser(
      id: 'usr-wrk-${DateTime.now().millisecondsSinceEpoch}',
      name: record.preview.workerName,
      email: record.email,
      phone: record.preview.phone,
      role: ServioRole.worker,
      isVerified: true,
      employeeId: record.preview.employeeId,
      organizationName: record.preview.organizationName,
    );
    _accounts[record.email] = MockAuthAccountRecord(
      user: activatedUser,
      password: password,
    );
    _usedInvitationTokens.add(record.preview.token);
    notifyListeners();
    return AuthActionResult.success(
      role: ServioRole.worker,
      user: activatedUser,
      message: 'Akun Teknisi Berhasil Diaktifkan!',
    );
  }

  /// Step 1 of password reset: validates email and stores reset target.
  Future<AuthActionResult> startPasswordReset(String email) async {
    final emailError = FormValidators.validateEmail(email);
    if (emailError != null) {
      return AuthActionResult.failure(emailError);
    }

    final normalizedEmail = email.trim().toLowerCase();
    if (!_accounts.containsKey(normalizedEmail)) {
      return const AuthActionResult.failure(
        'Akun dengan email tersebut tidak ditemukan.',
      );
    }

    _pendingResetEmail = normalizedEmail;
    _isResetOtpVerified = false;
    notifyListeners();

    return AuthActionResult.success(
      message: 'Kode pemulihan telah dikirim ke $normalizedEmail',
    );
  }

  /// Step 2 of password reset: verifies 6-digit recovery OTP.
  Future<AuthActionResult> verifyPasswordResetOtp(String otp) async {
    if (_pendingResetEmail == null) {
      return const AuthActionResult.failure(
        'Sesi pemulihan kata sandi tidak ditemukan.',
      );
    }

    final otpError = FormValidators.validateOtp(otp);
    if (otpError != null) {
      return AuthActionResult.failure(otpError);
    }

    if (otp.trim() != MockAuthUsers.demoOtpCode) {
      return const AuthActionResult.failure(
        'Kode OTP tidak valid. Gunakan 123456 untuk simulasi.',
      );
    }

    _isResetOtpVerified = true;
    notifyListeners();

    return const AuthActionResult.success(
      message: 'Kode OTP berhasil diverifikasi.',
    );
  }

  /// Step 3 of password reset: updates the mock account password.
  Future<AuthActionResult> completePasswordReset(String newPassword) async {
    final resetEmail = _pendingResetEmail;
    if (resetEmail == null || !_isResetOtpVerified) {
      return const AuthActionResult.failure(
        'Silakan verifikasi kode OTP terlebih dahulu.',
      );
    }

    final passwordError = FormValidators.validatePassword(newPassword);
    if (passwordError != null) {
      return AuthActionResult.failure(passwordError);
    }

    final record = _accounts[resetEmail];
    if (record == null) {
      return const AuthActionResult.failure('Akun tidak ditemukan.');
    }

    _accounts[resetEmail] = record.copyWith(password: newPassword);
    _pendingResetEmail = null;
    _isResetOtpVerified = false;
    notifyListeners();

    return const AuthActionResult.success(
      message: 'Kata sandi berhasil diperbarui. Silakan masuk kembali.',
    );
  }

  /// Direct token-based reset used by `/auth/reset-password`.
  Future<AuthActionResult> completeDirectPasswordReset({
    required String email,
    required String newPassword,
    required String resetToken,
  }) async {
    if (resetToken.trim().length < 4) {
      return const AuthActionResult.failure(
        'Token reset kata sandi tidak valid atau kedaluwarsa.',
      );
    }
    final pwdError = FormValidators.validatePassword(newPassword);
    if (pwdError != null) {
      return AuthActionResult.failure(pwdError);
    }
    final normalized = email.trim().toLowerCase();
    final targetEmail = _accounts.containsKey(normalized)
        ? normalized
        : MockAuthUsers.demoCustomerEmail;
    final record = _accounts[targetEmail];
    if (record != null) {
      _accounts[targetEmail] = record.copyWith(password: newPassword);
    }
    _pendingResetEmail = null;
    _isResetOtpVerified = false;
    notifyListeners();
    return AuthActionResult.success(
      message: 'Kata sandi untuk $targetEmail berhasil diatur ulang.',
    );
  }

  /// Updates editable profile metadata for the active authenticated user (`CUST-27`).
  Future<AuthActionResult> updateProfile({
    required String displayName,
    String? phone,
    String? bio,
    String? gender,
    String? birthDate,
    String? emergencyContact,
    String? avatarLabel,
    bool clearAvatarLabel = false,
  }) async {
    final user = _currentUser;
    if (user == null || isGuest) {
      return const AuthActionResult.failure(
        'Silakan masuk untuk memperbarui profil.',
      );
    }

    final nameError = FormValidators.validateRequired(displayName, 'Nama tampilan');
    if (nameError != null) {
      return AuthActionResult.failure(nameError);
    }

    String nextPhone = user.phone;
    if (phone != null) {
      final phoneError = FormValidators.validatePhone(phone);
      if (phoneError != null) {
        return AuthActionResult.failure(phoneError);
      }
      nextPhone = phone.trim();
    }

    final trimmedBio = bio?.trim();
    final trimmedEmergency = emergencyContact?.trim();
    final updated = user.copyWith(
      name: displayName.trim(),
      phone: nextPhone,
      bio: (trimmedBio == null || trimmedBio.isEmpty) ? null : trimmedBio,
      gender: gender ?? user.gender,
      birthDate: birthDate?.trim() ?? user.birthDate,
      emergencyContact:
          (trimmedEmergency == null || trimmedEmergency.isEmpty)
          ? null
          : trimmedEmergency,
      avatarLabel: avatarLabel ?? user.avatarLabel,
      clearAvatarLabel: clearAvatarLabel,
    );

    final emailKey = updated.email.trim().toLowerCase();
    final existing = _accounts[emailKey];
    if (existing != null) {
      _accounts[emailKey] = existing.copyWith(user: updated);
    }
    await _activateUserSession(updated);
    return AuthActionResult.success(
      role: updated.role,
      user: updated,
      message: 'Profil berhasil diperbarui.',
    );
  }

  /// Permanently stores 16-digit NIK once when omitted during Option B registration.
  Future<AuthActionResult> completeNik(String nik) async {
    final user = _currentUser;
    if (user == null || isGuest) {
      return const AuthActionResult.failure(
        'Silakan masuk untuk melengkapi NIK.',
      );
    }
    if (user.nik != null && user.nik!.trim().isNotEmpty) {
      return const AuthActionResult.failure(
        'NIK sudah tersimpan permanen dan tidak dapat diubah.',
      );
    }
    final nikError = FormValidators.validateNik(nik);
    if (nikError != null) {
      return AuthActionResult.failure(nikError);
    }

    final updated = user.copyWith(nik: nik.trim());
    final emailKey = updated.email.trim().toLowerCase();
    final existing = _accounts[emailKey];
    if (existing != null) {
      _accounts[emailKey] = existing.copyWith(user: updated);
    }
    await _activateUserSession(updated);
    return AuthActionResult.success(
      role: updated.role,
      user: updated,
      message: 'NIK berhasil diverifikasi dan dikunci permanen.',
    );
  }

  /// Changes the authenticated user's password after verifying [oldPassword].
  Future<AuthActionResult> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null || isGuest) {
      return const AuthActionResult.failure(
        'Silakan masuk untuk mengganti kata sandi.',
      );
    }
    final emailKey = user.email.trim().toLowerCase();
    final record = _accounts[emailKey];
    if (record == null || record.password != oldPassword) {
      return const AuthActionResult.failure('Kata sandi lama tidak sesuai.');
    }
    final pwdError = FormValidators.validatePassword(newPassword);
    if (pwdError != null) {
      return AuthActionResult.failure(pwdError);
    }

    _accounts[emailKey] = record.copyWith(password: newPassword);
    notifyListeners();
    return const AuthActionResult.success(
      message: 'Kata sandi diperbarui. Sesi perangkat lain dicabut.',
    );
  }

  /// Logs out the current user and returns session role to Guest.
  Future<void> logout() async {
    _currentUser = null;
    _clearPendingAuthFlows();
    notifyListeners();
    await _clearPersistedUser();
  }

  Future<void> _activateUserSession(AppUser user) async {
    _currentUser = user;
    _clearPendingAuthFlows();
    notifyListeners();
    await _persistUser(user);
  }

  void _clearPendingAuthFlows() {
    _pendingRegistration = null;
    _registrationResendCount = 0;
    _pendingResetEmail = null;
    _isResetOtpVerified = false;
  }

  Future<void> _persistUser(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(sessionUserStorageKey, jsonEncode(user.toJson()));
    await prefs.setString(sessionRoleStorageKey, user.role.name);
  }

  Future<void> _clearPersistedUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(sessionUserStorageKey);
    await prefs.remove(sessionRoleStorageKey);
  }
}
