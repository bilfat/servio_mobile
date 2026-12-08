import 'package:servio_mobile/core/utils/form_validators.dart';

/// Pure token extraction and input validation helpers for Worker/Staff invitation activation.
class InvitationTokenHelper {
  const InvitationTokenHelper._();

  /// Extracts a token from a full invitation URL or raw token string.
  static String? extractInvitationToken(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    final parsedUri = Uri.tryParse(trimmed);
    final queryToken = parsedUri?.queryParameters['token']?.trim();
    if (queryToken != null && queryToken.isNotEmpty) {
      return queryToken;
    }

    final match = RegExp(r'token=([a-zA-Z0-9_\-\.]+)').firstMatch(trimmed);
    if (match != null) {
      return match.group(1)?.trim();
    }

    return trimmed;
  }

  /// Validates mandatory password and worker identity/SOP fields before activation.
  static String? validateWorkerInvitationInput({
    required bool isStaff,
    required String password,
    required String displayName,
    required String phone,
    required bool sopAgreed,
  }) {
    final passwordError = FormValidators.validatePassword(password);
    if (passwordError != null) return passwordError;

    if (!isStaff) {
      final nameError = FormValidators.validateRequired(
        displayName,
        'Nama lengkap sesuai KTP',
      );
      if (nameError != null) return nameError;
      final phoneError = FormValidators.validatePhone(phone);
      if (phoneError != null) return phoneError;
      if (!sopAgreed) {
        return 'Anda harus menyetujui Pakta Integritas & SOP Teknisi.';
      }
    }
    return null;
  }
}
