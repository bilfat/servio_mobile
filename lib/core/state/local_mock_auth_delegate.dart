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

/// Offline and prototype mock authentication handler backed by [MockAuthUsers].
class LocalMockAuthDelegate {
  final Map<String, MockAuthAccountRecord> accounts =
      MockAuthUsers.createSeededAccounts();
  final Set<String> usedInvitationTokens = <String>{};

  AuthActionResult loginWithCredentials({
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final record = accounts[normalizedEmail];
    if (record == null || record.password != password) {
      return const AuthActionResult.failure('Email atau kata sandi tidak sesuai');
    }

    if (!record.user.isVerified) {
      return const AuthActionResult.failure(
        'Akun belum terverifikasi. Silakan selesaikan verifikasi OTP.',
        requiresVerification: true,
      );
    }

    return AuthActionResult.success(
      role: record.user.role,
      user: record.user,
      message: 'Berhasil masuk sebagai ${record.user.name}',
    );
  }

  AppUser resolveGoogleSimulationUser(String email) {
    final normalized = email.trim().toLowerCase();
    final existing = accounts[normalized]?.user ?? MockAuthUsers.demoCustomer;
    final linked = existing.copyWith(googleLinked: true);
    if (accounts.containsKey(normalized)) {
      accounts[normalized] = accounts[normalized]!.copyWith(user: linked);
    }
    return linked;
  }

  AppUser resolveDemoRoleUser(ServioRole role) {
    return switch (role) {
      ServioRole.customer =>
        accounts[MockAuthUsers.demoCustomerEmail]?.user ??
            MockAuthUsers.demoCustomer,
      ServioRole.worker =>
        accounts[MockAuthUsers.demoWorkerEmail]?.user ??
            MockAuthUsers.demoWorker,
      ServioRole.guest => MockAuthUsers.demoCustomer,
    };
  }

  bool isVerifiedRegisteredEmail(String normalizedEmail) {
    final existing = accounts[normalizedEmail];
    return existing != null && existing.user.isVerified;
  }

  AuthActionResult verifyRegistrationOtp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String otp,
    String? optionalNik,
    String? optionalKtpLabel,
    String? optionalKycAddress,
  }) {
    if (otp.trim() != MockAuthUsers.demoOtpCode) {
      return const AuthActionResult.failure(
        'Kode OTP tidak valid. Gunakan 123456 untuk simulasi.',
      );
    }

    final cleanNik = optionalNik?.trim();
    final newUser = AppUser(
      id: 'usr-cust-${DateTime.now().millisecondsSinceEpoch}',
      name: fullName,
      email: email,
      phone: phone,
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

    accounts[email] = MockAuthAccountRecord(user: newUser, password: password);

    return AuthActionResult.success(
      role: ServioRole.customer,
      user: newUser,
      message: 'Pendaftaran berhasil! Selamat datang di Servio.',
    );
  }

  WorkerInvitationPreview? previewWorkerInvitation(String rawToken) {
    final record = MockAuthUsers.findInvitation(rawToken);
    if (record == null) return null;
    if (usedInvitationTokens.contains(record.preview.token)) {
      return null;
    }
    return record.preview;
  }

  /// Validates worker/staff invitation activation inputs before submission.
  static String? validateWorkerInvitationInput({
    required bool isStaff,
    required String password,
    required String displayName,
    required String phone,
    required bool sopAgreed,
  }) {
    final passwordError = FormValidators.validatePassword(password);
    if (passwordError != null) return passwordError;
    if (isStaff) return null;

    final nameError = FormValidators.validateRequired(
      displayName,
      'Nama lengkap sesuai KTP',
    );
    if (nameError != null) return nameError;
    final phoneError = FormValidators.validatePhone(phone);
    if (phoneError != null) return phoneError;
    if (!sopAgreed) {
      return 'Anda wajib menyetujui SOP Kerja & Etika Layanan SERVIO.';
    }
    return null;
  }

  AuthActionResult completeWorkerInvitation({
    required String token,
    required String password,
    required String displayName,
    required String phone,
    required String gender,
    required String birthDate,
    required bool sopAgreed,
  }) {
    final record = MockAuthUsers.findInvitation(token);
    if (record == null) {
      return const AuthActionResult.failure(
        'Token undangan tidak valid atau sudah kedaluwarsa.',
      );
    }
    if (usedInvitationTokens.contains(record.preview.token)) {
      return const AuthActionResult.failure(
        'Undangan ini sudah pernah digunakan.',
      );
    }

    final passwordError = FormValidators.validatePassword(password);
    if (passwordError != null) {
      return AuthActionResult.failure(passwordError);
    }

    if (record.preview.isStaff) {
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
      accounts[record.email] = MockAuthAccountRecord(
        user: staffUser,
        password: password,
      );
      usedInvitationTokens.add(record.preview.token);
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

    accounts[record.email] = MockAuthAccountRecord(
      user: workerUser,
      password: password,
    );
    usedInvitationTokens.add(record.preview.token);

    return AuthActionResult.success(
      role: ServioRole.worker,
      user: workerUser,
      message: 'Akun Teknisi Berhasil Diaktifkan!',
    );
  }

  AuthActionResult acceptWorkerQuickActivation({
    required String token,
    required String password,
    required String confirmPassword,
  }) {
    final record = MockAuthUsers.findInvitation(token);
    if (record == null) {
      return const AuthActionResult.failure(
        'Token undangan tidak ditemukan atau tidak valid.',
      );
    }
    if (usedInvitationTokens.contains(record.preview.token)) {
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
    accounts[record.email] = MockAuthAccountRecord(
      user: activatedUser,
      password: password,
    );
    usedInvitationTokens.add(record.preview.token);
    return AuthActionResult.success(
      role: ServioRole.worker,
      user: activatedUser,
      message: 'Akun Teknisi Berhasil Diaktifkan!',
    );
  }

  bool hasAccount(String normalizedEmail) =>
      accounts.containsKey(normalizedEmail);

  AuthActionResult completePasswordReset({
    required String email,
    required String newPassword,
  }) {
    final record = accounts[email];
    if (record == null) {
      return const AuthActionResult.failure('Akun tidak ditemukan.');
    }
    accounts[email] = record.copyWith(password: newPassword);
    return const AuthActionResult.success(
      message: 'Kata sandi berhasil diperbarui. Silakan masuk kembali.',
    );
  }

  AuthActionResult completeDirectPasswordReset({
    required String email,
    required String newPassword,
    required String resetToken,
  }) {
    if (resetToken.trim().length < 4) {
      return const AuthActionResult.failure(
        'Token reset kata sandi tidak valid atau kedaluwarsa.',
      );
    }
    final normalized = email.trim().toLowerCase();
    final targetEmail = accounts.containsKey(normalized)
        ? normalized
        : MockAuthUsers.demoCustomerEmail;
    final record = accounts[targetEmail];
    if (record != null) {
      accounts[targetEmail] = record.copyWith(password: newPassword);
    }
    return AuthActionResult.success(
      message: 'Kata sandi untuk $targetEmail berhasil diatur ulang.',
    );
  }

  void syncUserRecord(AppUser updated) {
    final emailKey = updated.email.trim().toLowerCase();
    final existing = accounts[emailKey];
    if (existing != null) {
      accounts[emailKey] = existing.copyWith(user: updated);
    }
  }

  /// Applies profile metadata updates locally for offline and demo sessions.
  AppUser updateProfile({
    required AppUser user,
    required String displayName,
    String? phone,
    String? bio,
    String? gender,
    String? birthDate,
    String? emergencyContact,
    String? avatarLabel,
    bool clearAvatarLabel = false,
  }) {
    final trimmedBio = bio?.trim();
    final trimmedEmergency = emergencyContact?.trim();
    final updated = user.copyWith(
      name: displayName.trim(),
      phone: phone ?? user.phone,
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
    syncUserRecord(updated);
    return updated;
  }

  AuthActionResult changePassword({
    required AppUser user,
    required String oldPassword,
    required String newPassword,
  }) {
    final emailKey = user.email.trim().toLowerCase();
    final record = accounts[emailKey];
    if (record == null || record.password != oldPassword) {
      return const AuthActionResult.failure('Kata sandi lama tidak sesuai.');
    }
    accounts[emailKey] = record.copyWith(password: newPassword);
    return const AuthActionResult.success(
      message: 'Kata sandi diperbarui. Sesi perangkat lain dicabut.',
    );
  }
}
