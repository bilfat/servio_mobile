import 'package:servio_mobile/core/constants/app_constants.dart';

/// Centralized form field validators aligned with Servio backend rules.
class FormValidators {
  const FormValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _phoneRegex = RegExp(r'^(\+62|62|0)8[1-9][0-9]{6,11}$');
  static final RegExp _nikRegex = RegExp(r'^[0-9]{16}$');

  /// Validates that [value] is non-null and non-empty after trimming.
  static String? validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  /// Validates a required email address.
  static String? validateEmail(String? value) {
    final requiredError = validateRequired(value, 'Email');
    if (requiredError != null) return requiredError;
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  /// Validates a required Indonesian mobile phone number (`08...`, `628...`, `+628...`).
  static String? validatePhone(String? value) {
    final requiredError = validateRequired(value, 'Nomor telepon');
    if (requiredError != null) return requiredError;
    final normalized = value!.replaceAll(RegExp(r'[\s-]'), '');
    if (normalized.length > 20 || !_phoneRegex.hasMatch(normalized)) {
      return 'Format nomor telepon tidak valid';
    }
    return null;
  }

  /// Validates a password with at least [AppConstants.minPasswordLength] characters.
  static String? validatePassword(String? value) {
    final requiredError = validateRequired(value, 'Kata sandi');
    if (requiredError != null) return requiredError;
    if (value!.length < AppConstants.minPasswordLength) {
      return 'Kata sandi minimal ${AppConstants.minPasswordLength} karakter';
    }
    return null;
  }

  /// Validates that [value] matches [original].
  static String? validateConfirmPassword(String? value, String original) {
    final requiredError = validateRequired(value, 'Konfirmasi kata sandi');
    if (requiredError != null) return requiredError;
    if (value != original) {
      return 'Konfirmasi kata sandi tidak cocok';
    }
    return null;
  }

  /// Validates a numeric OTP code of length [AppConstants.otpLength].
  static String? validateOtp(String? value) {
    final requiredError = validateRequired(value, 'Kode OTP');
    if (requiredError != null) return requiredError;
    final trimmed = value!.trim();
    final otpRegex = RegExp('^\\d{${AppConstants.otpLength}}\$');
    if (!otpRegex.hasMatch(trimmed)) {
      return 'Kode OTP harus ${AppConstants.otpLength} digit angka';
    }
    return null;
  }

  /// Validates a 16-digit Indonesian NIK.
  static String? validateNik(String? value) {
    final requiredError = validateRequired(value, 'NIK');
    if (requiredError != null) return requiredError;
    if (!_nikRegex.hasMatch(value!.trim())) {
      return 'NIK harus 16 digit angka';
    }
    return null;
  }
}
