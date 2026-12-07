import 'package:flutter/foundation.dart';

import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/state/local_mock_auth_delegate.dart';
import 'package:servio_mobile/core/state/session_persistence_store.dart';
import 'package:servio_mobile/core/utils/form_validators.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/models/worker_invitation_preview.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';

export 'package:servio_mobile/core/state/local_mock_auth_delegate.dart'
    show AuthActionResult;

/// Manages session state, onboarding flag, and live/offline auth flows.
class AppSessionController extends ChangeNotifier {
  AppSessionController({
    AuthApiService? authService,
    TokenStorage? tokenStorage,
    bool useMockAuthFallback = true,
    bool? enableLocalDemoFallback,
  }) : _tokenStorage = tokenStorage ?? TokenStorage(),
       enableLocalDemoFallback = enableLocalDemoFallback ?? useMockAuthFallback,
       _authService =
           authService ??
           ((enableLocalDemoFallback ?? useMockAuthFallback)
               ? null
               : AuthApiService(tokenStorage: tokenStorage ?? TokenStorage()));

  static const String onboardingStorageKey =
      SessionPersistenceStore.onboardingKey;
  static const String sessionUserStorageKey =
      SessionPersistenceStore.sessionUserKey;
  static const String sessionRoleStorageKey =
      SessionPersistenceStore.sessionRoleKey;
  static const String pendingRegStorageKey =
      SessionPersistenceStore.pendingRegKey;

  final TokenStorage _tokenStorage;
  final AuthApiService? _authService;
  final bool enableLocalDemoFallback;
  final SessionPersistenceStore _store = const SessionPersistenceStore();
  final LocalMockAuthDelegate _mockDelegate = LocalMockAuthDelegate();
  final Map<String, WorkerInvitationPreview> _cachedInvitationPreviews =
      <String, WorkerInvitationPreview>{};

  AppUser? _currentUser;
  bool _hasSeenOnboarding = false;
  bool _isInitialized = false;

  PendingCustomerRegistration? _pendingRegistration;
  int _registrationResendCount = 0;

  String? _pendingResetEmail;
  String? _pendingResetGrant;
  bool _isResetOtpVerified = false;

  AppUser? get currentUser => _currentUser;
  ServioRole get currentRole => _currentUser?.role ?? ServioRole.guest;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get isInitialized => _isInitialized;
  bool get isLiveAuth => _authService != null;
  AuthApiService? get authService => _authService;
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

  /// Loads onboarding status, cached session user, and refreshes `/auth/me` if a token exists.
  Future<void> loadInitialState() async {
    _hasSeenOnboarding = await _store.readHasSeenOnboarding();
    _currentUser = await _store.readCachedUser();
    _pendingRegistration = await _store.readPendingRegistration();

    if (_authService != null) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        try {
          final freshUser = await _authService.fetchMe();
          if (freshUser.role != ServioRole.guest) {
            _currentUser = freshUser;
            await _store.saveUser(freshUser);
          } else {
            await _clearAuthenticatedSession();
          }
        } on ApiException catch (e) {
          if (e.isUnauthorized) {
            await _clearAuthenticatedSession();
          }
        } catch (_) {
          // Keep cached user when network is unavailable.
        }
      }
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Clears active session state when the backend rejects a Bearer token with 401.
  Future<void> handleUnauthorized() async {
    await _clearAuthenticatedSession();
    notifyListeners();
  }

  /// Marks onboarding as completed and persists the flag locally.
  Future<void> markOnboardingSeen() async {
    _hasSeenOnboarding = true;
    notifyListeners();
    await _store.markOnboardingSeen();
  }

  /// Clears any authenticated user and activates Guest browsing mode.
  Future<void> enterGuestMode() async {
    _clearPendingAuthFlows();
    await _clearAuthenticatedSession();
    notifyListeners();
  }

  /// Stores a pending verification email (e.g. after 403 `IDENTITY_VERIFICATION_REQUIRED`).
  Future<void> setPendingVerificationEmail(
    String email, {
    String password = '',
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return;
    final pending = PendingCustomerRegistration(
      fullName: '',
      email: normalized,
      phone: '',
      password: password,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    _pendingRegistration = pending;
    _registrationResendCount = 0;
    notifyListeners();
    await _store.savePendingRegistration(pending);
  }

  /// Authenticates Customer or Worker via 1-door login (`POST /auth/login` or offline fallback).
  Future<AuthActionResult> loginWithCredentials({
    required String email,
    required String password,
  }) async {
    final emailError = FormValidators.validateEmail(email);
    if (emailError != null) return AuthActionResult.failure(emailError);
    final passwordError = FormValidators.validateRequired(password, 'Kata sandi');
    if (passwordError != null) return AuthActionResult.failure(passwordError);

    final normalizedEmail = email.trim().toLowerCase();
    if (_authService != null) {
      try {
        final payload = await _authService.login(
          identifier: normalizedEmail,
          password: password,
        );
        await _activateUserSession(payload.user);
        return AuthActionResult.success(
          role: payload.user.role,
          user: payload.user,
          message: 'Berhasil masuk sebagai ${payload.user.name}',
        );
      } on ApiException catch (e) {
        final needsOtp = e.code == 'IDENTITY_VERIFICATION_REQUIRED';
        if (needsOtp) {
          await setPendingVerificationEmail(
            normalizedEmail,
            password: password,
          );
        }
        return AuthActionResult.failure(
          e.message,
          requiresVerification: needsOtp,
        );
      }
    }

    final result = _mockDelegate.loginWithCredentials(
      email: normalizedEmail,
      password: password,
    );
    if (result.requiresVerification) {
      await setPendingVerificationEmail(normalizedEmail, password: password);
      return result;
    }
    if (result.isSuccess && result.user != null) {
      await _activateUserSession(result.user!);
    }
    return result;
  }

  /// Simulates Google OAuth customer login with linked SSO metadata (`CUST-01`/`SCR-03`).
  Future<AuthActionResult> loginWithGoogleSimulation({
    String email = MockAuthUsers.demoCustomerEmail,
  }) async {
    final linked = _mockDelegate.resolveGoogleSimulationUser(email);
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
    _mockDelegate.syncUserRecord(updated);
    await _activateUserSession(updated);
  }

  /// Activates a deterministic demo session for prototype role switching.
  Future<void> loginDemoRole(ServioRole role) async {
    if (role == ServioRole.guest) {
      await enterGuestMode();
      return;
    }
    await _activateUserSession(_mockDelegate.resolveDemoRoleUser(role));
  }

  /// Step 1 of Customer Opsi B registration: validates fields and requests Brevo OTP.
  Future<AuthActionResult> startCustomerRegistration({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final nameError = FormValidators.validateRequired(fullName, 'Nama lengkap');
    if (nameError != null) return AuthActionResult.failure(nameError);
    if (fullName.trim().length < 2) {
      return const AuthActionResult.failure('Nama lengkap minimal 2 karakter');
    }

    final emailError = FormValidators.validateEmail(email);
    if (emailError != null) return AuthActionResult.failure(emailError);

    final phoneError = FormValidators.validatePhone(phone);
    if (phoneError != null) return AuthActionResult.failure(phoneError);

    final passwordError = FormValidators.validatePassword(password);
    if (passwordError != null) return AuthActionResult.failure(passwordError);

    final normalizedEmail = email.trim().toLowerCase();
    String? challengeId;

    if (_authService != null) {
      try {
        final challenge = await _authService.registerCustomer(
          fullName: fullName.trim(),
          email: normalizedEmail,
          phone: phone.trim(),
          password: password,
        );
        challengeId = challenge.challengeId;
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    } else if (_mockDelegate.isVerifiedRegisteredEmail(normalizedEmail)) {
      return const AuthActionResult.failure(
        'Email sudah terdaftar. Silakan masuk ke akun Anda.',
      );
    }

    final pending = PendingCustomerRegistration(
      fullName: fullName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      password: password,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
      challengeId: challengeId,
    );
    _pendingRegistration = pending;
    _registrationResendCount = 0;
    notifyListeners();
    await _store.savePendingRegistration(pending);

    return AuthActionResult.success(
      message: _authService != null
          ? 'Kode OTP telah dikirim ke $normalizedEmail via Servio Mail'
          : 'Kode OTP telah dikirim ke $normalizedEmail (berlaku 1 jam)',
    );
  }

  /// Step 2 of Customer Opsi B registration: verifies 6-digit OTP and activates session.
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
    if (otpError != null) return AuthActionResult.failure(otpError);

    final cleanNik = optionalNik?.trim();
    if (cleanNik != null && cleanNik.isNotEmpty) {
      final nikErr = FormValidators.validateNik(cleanNik);
      if (nikErr != null) return AuthActionResult.failure(nikErr);
    }

    if (_authService != null) {
      try {
        await _authService.verifyRegistrationOtp(
          identifier: pending.email,
          otp: otp.trim(),
          challengeId: pending.challengeId,
        );
        _pendingRegistration = null;
        _registrationResendCount = 0;
        await _store.clearPendingRegistration();

        if (pending.password.isEmpty) {
          notifyListeners();
          return const AuthActionResult.success(
            message: 'Akun berhasil diverifikasi! Silakan masuk.',
          );
        }

        final payload = await _authService.login(
          identifier: pending.email,
          password: pending.password,
        );
        var activeUser = payload.user;
        if (cleanNik != null && cleanNik.isNotEmpty) {
          try {
            final maskedNik = await _authService.submitCustomerNik(cleanNik);
            activeUser = activeUser.copyWith(nik: maskedNik);
          } catch (_) {
            // Registration succeeded; NIK can be completed later in Profile.
          }
        }
        await _activateUserSession(activeUser);
        return AuthActionResult.success(
          role: activeUser.role,
          user: activeUser,
          message: 'Pendaftaran berhasil! Selamat datang di Servio.',
        );
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    }

    final mockResult = _mockDelegate.verifyRegistrationOtp(
      fullName: pending.fullName,
      email: pending.email,
      phone: pending.phone,
      password: pending.password,
      otp: otp,
      optionalNik: optionalNik,
      optionalKtpLabel: optionalKtpLabel,
      optionalKycAddress: optionalKycAddress,
    );
    if (!mockResult.isSuccess || mockResult.user == null) return mockResult;

    _pendingRegistration = null;
    _registrationResendCount = 0;
    await _store.clearPendingRegistration();
    await _activateUserSession(mockResult.user!);
    return mockResult;
  }

  /// Resends the 6-digit registration OTP via Brevo.
  Future<AuthActionResult> resendRegistrationOtp() async {
    final pending = _pendingRegistration;
    if (pending == null) {
      return const AuthActionResult.failure('Sesi pendaftaran tidak ditemukan.');
    }

    if (_authService != null) {
      try {
        final nextId = await _authService.resendOtp(
          identifier: pending.email,
          challengeId: pending.challengeId,
        );
        if (nextId != null && nextId.isNotEmpty) {
          _pendingRegistration = pending.copyWith(challengeId: nextId);
          await _store.savePendingRegistration(_pendingRegistration!);
        }
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    }

    _registrationResendCount += 1;
    notifyListeners();
    return AuthActionResult.success(
      message: _authService != null
          ? 'Kode OTP telah dikirim ke email Anda via Servio Mail.'
          : 'Kode OTP simulasi telah dikirim ulang.',
    );
  }

  /// Synchronously previews demo Worker/Staff invitations for offline/prototype usage.
  WorkerInvitationPreview? previewWorkerInvitation(String rawToken) =>
      _mockDelegate.previewWorkerInvitation(rawToken);

  /// Previews a Worker/Staff invitation via `GET /invitations/{token}/preview` with demo fallback.
  Future<WorkerInvitationPreview?> previewWorkerInvitationAsync(
    String rawToken,
  ) async {
    final extracted = MockAuthUsers.extractInvitationToken(rawToken);
    if (extracted == null || extracted.isEmpty) return null;

    if (_authService != null) {
      try {
        final preview = await _authService.previewInvitation(extracted);
        _cachedInvitationPreviews[preview.token] = preview;
        return preview;
      } on ApiException catch (e) {
        if (enableLocalDemoFallback && e.isNetworkError) {
          return _mockDelegate.previewWorkerInvitation(rawToken);
        }
        rethrow;
      }
    }
    return _mockDelegate.previewWorkerInvitation(rawToken);
  }

  /// Activates an invited Worker/Staff account via `POST /invitations/{token}/accept`.
  Future<AuthActionResult> completeWorkerInvitation({
    required String token,
    required String password,
    required String displayName,
    required String phone,
    required String gender,
    required String birthDate,
    required bool sopAgreed,
  }) async {
    if (_authService != null) {
      try {
        final cleanToken =
            MockAuthUsers.extractInvitationToken(token) ?? token.trim();
        var preview = _cachedInvitationPreviews[cleanToken];
        preview ??= await previewWorkerInvitationAsync(cleanToken);
        final isStaff = preview?.isStaff ?? false;

        final passwordError = FormValidators.validatePassword(password);
        if (passwordError != null) return AuthActionResult.failure(passwordError);

        if (!isStaff) {
          final nameError = FormValidators.validateRequired(
            displayName,
            'Nama lengkap sesuai KTP',
          );
          if (nameError != null) return AuthActionResult.failure(nameError);
          final effectivePhone = phone.trim().isEmpty
              ? (preview?.phone ?? '')
              : phone.trim();
          final phoneError = FormValidators.validatePhone(effectivePhone);
          if (phoneError != null) return AuthActionResult.failure(phoneError);
          if (!sopAgreed) {
            return const AuthActionResult.failure(
              'Anda wajib menyetujui SOP Kerja & Etika Layanan SERVIO.',
            );
          }
        }

        final payload = await _authService.acceptInvitation(
          token: cleanToken,
          password: password,
          email: preview?.rawEmail,
          displayName: displayName,
          phone: phone.trim().isEmpty ? preview?.phone : phone.trim(),
          gender: isStaff ? null : gender,
          birthDate: isStaff ? null : birthDate,
          sopAgreed: isStaff ? null : sopAgreed,
          autoLogin: !isStaff,
        );

        if (isStaff) {
          notifyListeners();
          return AuthActionResult.success(
            role: ServioRole.worker,
            user: payload.user,
            message: 'Akun Staf Berhasil Diaktifkan!',
          );
        }

        if (payload.token.isNotEmpty) {
          await _activateUserSession(payload.user);
        }
        return AuthActionResult.success(
          role: payload.user.role,
          user: payload.user,
          message: 'Akun Teknisi Berhasil Diaktifkan!',
        );
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    }

    final result = _mockDelegate.completeWorkerInvitation(
      token: token,
      password: password,
      displayName: displayName,
      phone: phone,
      gender: gender,
      birthDate: birthDate,
      sopAgreed: sopAgreed,
    );
    if (!result.isSuccess || result.user == null) return result;
    if (MockAuthUsers.findInvitation(token)?.preview.isStaff == true) {
      notifyListeners();
    } else {
      await _activateUserSession(result.user!);
    }
    return result;
  }

  /// Quick invitation acceptance for `/worker/activate` (`POST /invitations/{token}/accept`).
  Future<AuthActionResult> acceptWorkerQuickActivation({
    required String token,
    required String password,
    required String confirmPassword,
  }) async {
    final passwordError = FormValidators.validatePassword(password);
    if (passwordError != null) return AuthActionResult.failure(passwordError);
    if (password != confirmPassword) {
      return const AuthActionResult.failure('Konfirmasi password tidak cocok.');
    }

    if (_authService != null) {
      try {
        final payload = await _authService.acceptInvitation(
          token: token,
          password: password,
          autoLogin: false,
        );
        notifyListeners();
        return AuthActionResult.success(
          role: payload.user.role,
          user: payload.user,
          message: 'Akun Teknisi Berhasil Diaktifkan!',
        );
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    }

    final result = _mockDelegate.acceptWorkerQuickActivation(
      token: token,
      password: password,
      confirmPassword: confirmPassword,
    );
    if (result.isSuccess) notifyListeners();
    return result;
  }

  /// Step 1 of password reset: validates email and requests recovery OTP.
  Future<AuthActionResult> startPasswordReset(String email) async {
    final emailError = FormValidators.validateEmail(email);
    if (emailError != null) return AuthActionResult.failure(emailError);

    final normalizedEmail = email.trim().toLowerCase();
    if (_authService != null) {
      try {
        await _authService.requestPasswordReset(identifier: normalizedEmail);
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    } else if (!_mockDelegate.hasAccount(normalizedEmail)) {
      return const AuthActionResult.failure(
        'Akun dengan email tersebut tidak ditemukan.',
      );
    }

    _pendingResetEmail = normalizedEmail;
    _pendingResetGrant = null;
    _isResetOtpVerified = false;
    notifyListeners();
    return AuthActionResult.success(
      message: 'Kode pemulihan telah dikirim ke $normalizedEmail',
    );
  }

  /// Step 2 of password reset: verifies 6-digit recovery OTP and caches `reset_grant`.
  Future<AuthActionResult> verifyPasswordResetOtp(String otp) async {
    final targetEmail = _pendingResetEmail;
    if (targetEmail == null) {
      return const AuthActionResult.failure(
        'Sesi pemulihan kata sandi tidak ditemukan.',
      );
    }

    final otpError = FormValidators.validateOtp(otp);
    if (otpError != null) return AuthActionResult.failure(otpError);

    if (_authService != null) {
      try {
        _pendingResetGrant = await _authService.verifyPasswordResetOtp(
          identifier: targetEmail,
          otp: otp.trim(),
        );
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    } else if (otp.trim() != MockAuthUsers.demoOtpCode) {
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

  /// Step 3 of password reset: updates password using the verified `reset_grant`.
  Future<AuthActionResult> completePasswordReset(
    String newPassword, {
    String? confirmPassword,
  }) async {
    final resetEmail = _pendingResetEmail;
    if (resetEmail == null || !_isResetOtpVerified) {
      return const AuthActionResult.failure(
        'Silakan verifikasi kode OTP terlebih dahulu.',
      );
    }

    final passwordError = FormValidators.validatePassword(newPassword);
    if (passwordError != null) return AuthActionResult.failure(passwordError);

    if (_authService != null) {
      final grant = _pendingResetGrant;
      if (grant == null || grant.isEmpty) {
        return const AuthActionResult.failure(
          'Token pemulihan kata sandi tidak ditemukan.',
        );
      }
      try {
        await _authService.resetPassword(
          resetGrant: grant,
          newPassword: newPassword,
          confirmPassword: confirmPassword ?? newPassword,
        );
        _clearResetFlow();
        notifyListeners();
        return const AuthActionResult.success(
          message: 'Kata sandi berhasil diperbarui. Silakan masuk kembali.',
        );
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    }

    final result = _mockDelegate.completePasswordReset(
      email: resetEmail,
      newPassword: newPassword,
    );
    if (result.isSuccess) {
      _clearResetFlow();
      notifyListeners();
    }
    return result;
  }

  /// Direct token-based reset used by `/auth/reset-password`.
  Future<AuthActionResult> completeDirectPasswordReset({
    required String email,
    required String newPassword,
    required String resetToken,
  }) async {
    final pwdError = FormValidators.validatePassword(newPassword);
    if (pwdError != null) return AuthActionResult.failure(pwdError);

    if (_authService != null) {
      if (resetToken.trim().isEmpty) {
        return const AuthActionResult.failure(
          'Token reset kata sandi wajib diisi.',
        );
      }
      try {
        await _authService.resetPassword(
          resetGrant: resetToken.trim(),
          newPassword: newPassword,
          confirmPassword: newPassword,
        );
        _clearResetFlow();
        notifyListeners();
        return const AuthActionResult.success(
          message: 'Kata sandi berhasil diatur ulang. Silakan masuk kembali.',
        );
      } on ApiException catch (e) {
        return AuthActionResult.failure(e.message);
      }
    }

    final result = _mockDelegate.completeDirectPasswordReset(
      email: email,
      newPassword: newPassword,
      resetToken: resetToken,
    );
    if (result.isSuccess) {
      _clearResetFlow();
      notifyListeners();
    }
    return result;
  }

  /// Refreshes the authenticated user's profile from `GET /profiles/me`.
  Future<AuthActionResult> refreshProfile() {
    return _runAuthorizedAction(
      unauthenticatedMessage: 'Silakan masuk terlebih dahulu.',
      action: (user) async {
        if (_authService == null) {
          return AuthActionResult.success(role: user.role, user: user);
        }
        final remote = await _authService.fetchMyProfile(
          fallbackRole: user.role,
        );
        final merged = _mergeRemoteUser(remote, user);
        _currentUser = merged;
        notifyListeners();
        await _store.saveUser(merged);
        return AuthActionResult.success(role: merged.role, user: merged);
      },
    );
  }

  /// Updates editable profile metadata (`PATCH /profiles/me` in live mode).
  Future<AuthActionResult> updateProfile({
    required String displayName,
    String? phone,
    String? bio,
    String? gender,
    String? birthDate,
    String? emergencyContact,
    String? avatarLabel,
    bool clearAvatarLabel = false,
  }) {
    return _runAuthorizedAction(
      unauthenticatedMessage: 'Silakan masuk untuk memperbarui profil.',
      action: (user) async {
        final nameError = FormValidators.validateRequired(
          displayName,
          'Nama tampilan',
        );
        if (nameError != null) return AuthActionResult.failure(nameError);

        var nextPhone = user.phone;
        if (phone != null) {
          final phoneError = FormValidators.validatePhone(phone);
          if (phoneError != null) return AuthActionResult.failure(phoneError);
          nextPhone = phone.trim();
        }

        if (_authService != null) {
          final remote = await _authService.updateMyProfile(
            displayName: displayName,
            phone: phone,
            bio: bio,
            gender: gender,
            birthDate: birthDate,
            emergencyContact: emergencyContact,
            fallbackRole: user.role,
          );
          final merged = _mergeRemoteUser(
            remote,
            user,
            avatarLabel: avatarLabel,
            clearAvatarLabel: clearAvatarLabel,
          );
          await _activateUserSession(merged);
          return AuthActionResult.success(
            role: merged.role,
            user: merged,
            message: 'Profil berhasil diperbarui.',
          );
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
        _mockDelegate.syncUserRecord(updated);
        await _activateUserSession(updated);
        return AuthActionResult.success(
          role: updated.role,
          user: updated,
          message: 'Profil berhasil diperbarui.',
        );
      },
    );
  }

  /// Uploads a profile avatar (`POST /profiles/me/avatar` in live mode).
  Future<AuthActionResult> uploadProfileAvatar({
    required List<int> bytes,
    required String filename,
    String? avatarLabel,
  }) {
    return _runAuthorizedAction(
      unauthenticatedMessage: 'Silakan masuk untuk mengunggah foto profil.',
      action: (user) async {
        String? nextAvatarUrl = user.avatarUrl;
        if (_authService != null) {
          nextAvatarUrl = await _authService.uploadAvatar(
            bytes: bytes,
            filename: filename,
          );
        }
        final updated = user.copyWith(
          avatarUrl: nextAvatarUrl,
          avatarLabel: avatarLabel ?? user.avatarLabel,
        );
        _mockDelegate.syncUserRecord(updated);
        await _activateUserSession(updated);
        return AuthActionResult.success(
          role: updated.role,
          user: updated,
          message: 'Foto profil berhasil diperbarui.',
        );
      },
    );
  }

  /// Permanently stores 16-digit NIK once (`POST /identity/customer/nik` in live mode).
  Future<AuthActionResult> completeNik(String nik) {
    return _runAuthorizedAction(
      unauthenticatedMessage: 'Silakan masuk untuk melengkapi NIK.',
      action: (user) async {
        if (user.nik != null && user.nik!.trim().isNotEmpty) {
          return const AuthActionResult.failure(
            'NIK sudah tersimpan permanen dan tidak dapat diubah.',
          );
        }
        final nikError = FormValidators.validateNik(nik);
        if (nikError != null) return AuthActionResult.failure(nikError);

        var storedNik = nik.trim();
        if (_authService != null) {
          storedNik = await _authService.submitCustomerNik(storedNik);
        }

        final updated = user.copyWith(nik: storedNik);
        _mockDelegate.syncUserRecord(updated);
        await _activateUserSession(updated);
        return AuthActionResult.success(
          role: updated.role,
          user: updated,
          message: 'NIK berhasil diverifikasi dan dikunci permanen.',
        );
      },
    );
  }

  /// Changes the authenticated user's password (`POST /auth/password/change` in live mode).
  Future<AuthActionResult> changePassword({
    required String oldPassword,
    required String newPassword,
  }) {
    return _runAuthorizedAction(
      unauthenticatedMessage: 'Silakan masuk untuk mengganti kata sandi.',
      action: (user) async {
        final pwdError = FormValidators.validatePassword(newPassword);
        if (pwdError != null) return AuthActionResult.failure(pwdError);

        if (_authService != null) {
          await _authService.changePassword(
            currentPassword: oldPassword,
            newPassword: newPassword,
          );
          return const AuthActionResult.success(
            message: 'Kata sandi diperbarui. Sesi perangkat lain dicabut.',
          );
        }

        final res = _mockDelegate.changePassword(
          user: user,
          oldPassword: oldPassword,
          newPassword: newPassword,
        );
        if (res.isSuccess) notifyListeners();
        return res;
      },
    );
  }

  /// Logs out the current user (`POST /auth/logout` in live mode) and returns to Guest.
  Future<void> logout() async {
    if (_authService != null) {
      try {
        await _authService.logout();
      } catch (_) {
        // Always complete local logout even if network or server session expired.
      }
    }
    await _clearAuthenticatedSession();
    _clearPendingAuthFlows();
    notifyListeners();
  }

  Future<AuthActionResult> _runAuthorizedAction({
    required String unauthenticatedMessage,
    required Future<AuthActionResult> Function(AppUser user) action,
  }) async {
    final user = _currentUser;
    if (user == null || isGuest) {
      return AuthActionResult.failure(unauthenticatedMessage);
    }
    try {
      return await action(user);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _clearAuthenticatedSession();
        notifyListeners();
      }
      return AuthActionResult.failure(e.message);
    }
  }

  AppUser _mergeRemoteUser(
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

  Future<void> _activateUserSession(AppUser user) async {
    _currentUser = user;
    _clearPendingAuthFlows();
    notifyListeners();
    await _store.saveUser(user);
  }

  Future<void> _clearAuthenticatedSession() async {
    _currentUser = null;
    await _tokenStorage.clearToken();
    await _store.clearUser();
  }

  void _clearPendingAuthFlows() {
    _pendingRegistration = null;
    _registrationResendCount = 0;
    _clearResetFlow();
  }

  void _clearResetFlow() {
    _pendingResetEmail = null;
    _pendingResetGrant = null;
    _isResetOtpVerified = false;
  }
}
