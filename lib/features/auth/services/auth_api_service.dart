import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/token_storage.dart';
import '../../account/models/account_feature_models.dart';
import '../models/app_user.dart';
import '../models/worker_invitation_preview.dart';
import '../utils/invitation_token_helper.dart';

/// Payload returned after a successful login or worker activation auto-login.
class AuthLoginPayload {
  const AuthLoginPayload({
    required this.token,
    required this.user,
    required this.rawRoleCode,
    this.sessionId,
    this.expiresAt,
  });

  final String token;
  final AppUser user;
  final String rawRoleCode;
  final String? sessionId;
  final String? expiresAt;
}

/// Payload returned by `POST /auth/register` containing the verification challenge.
class RegisterChallengePayload {
  const RegisterChallengePayload({
    required this.userId,
    required this.status,
    required this.destination,
    required this.verificationType,
    this.challengeId,
  });

  final String userId;
  final String status;
  final String destination;
  final String verificationType;
  final String? challengeId;
}

/// Payload returned when verifying a registration or recovery OTP challenge.
class OtpVerifyPayload {
  const OtpVerifyPayload({
    required this.verified,
    required this.nextStep,
    required this.accountStatus,
    this.resetGrant,
  });

  final bool verified;
  final String nextStep;
  final String accountStatus;
  final String? resetGrant;
}

/// Client for SERVIO Identity Service (`:8001`) auth, OTP, invitation, and profile endpoints.
class AuthApiService {
  AuthApiService({
    ApiClient? client,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _tokenStorage = tokenStorage ?? TokenStorage(),
       _client =
           client ??
           ApiClient(tokenStorage: tokenStorage ?? TokenStorage()),
       _baseUrl = (baseUrl ?? ApiConfig.identityBaseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final ApiClient _client;
  final TokenStorage _tokenStorage;
  final String _baseUrl;

  /// Authenticates a Customer or Worker via `POST /auth/login` and persists Bearer token.
  Future<AuthLoginPayload> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _client.post(
      '$_baseUrl/auth/login',
      authenticated: false,
      body: <String, dynamic>{
        'identifier': identifier.trim(),
        'password': password,
      },
    );

    final data = _unwrapDataMap(response);
    final rawRole = _extractRawRole(data);
    final parsedRole = ServioRole.parseBackendRole(rawRole);
    if (parsedRole == null) {
      throw const ApiException(
        statusCode: 403,
        code: 'MOBILE_ROLE_UNSUPPORTED',
        message:
            'Aplikasi mobile SERVIO hanya tersedia untuk Pelanggan dan Teknisi. Silakan masuk melalui portal web.',
      );
    }

    final token = _nonEmptyString(data['token']) ?? '';
    if (token.isEmpty) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_LOGIN_RESPONSE',
        message: 'Token autentikasi tidak ditemukan pada respons server.',
      );
    }

    final user = AppUser.fromBackendJson(data, fallbackRole: parsedRole);
    await _tokenStorage.saveToken(token);

    final sessionMap = _asMap(data['session']);
    return AuthLoginPayload(
      token: token,
      user: user,
      rawRoleCode: rawRole ?? '',
      sessionId: _nonEmptyString(sessionMap?['id']),
      expiresAt: _nonEmptyString(sessionMap?['expires_at']),
    );
  }

  /// Fetches the authenticated user's session context via `GET /auth/me`.
  Future<AppUser> fetchMe() async {
    final response = await _client.get('$_baseUrl/auth/me');
    final data = _unwrapDataMap(response);
    return AppUser.fromBackendJson(data);
  }

  /// Starts Customer Opsi B registration via `POST /auth/register`.
  Future<RegisterChallengePayload> registerCustomer({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await _client.post(
      '$_baseUrl/auth/register',
      authenticated: false,
      body: <String, dynamic>{
        'name': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        'registration_type': 'CUSTOMER',
      },
    );

    final data = _unwrapDataMap(response);
    final verification = _asMap(data['verification']);
    return RegisterChallengePayload(
      userId: _nonEmptyString(data['user_id']) ?? '',
      status: _nonEmptyString(data['status']) ?? 'VERIFICATION_REQUIRED',
      destination:
          _nonEmptyString(verification?['destination']) ?? email.trim(),
      verificationType:
          _nonEmptyString(verification?['type']) ?? 'EMAIL_VERIFICATION',
      challengeId:
          _nonEmptyString(verification?['challenge_id']) ??
          _nonEmptyString(verification?['id']) ??
          _nonEmptyString(data['challenge_id']),
    );
  }

  /// Verifies the 6-digit registration OTP via `POST /auth/verification/verify`.
  Future<OtpVerifyPayload> verifyRegistrationOtp({
    required String identifier,
    required String otp,
    String? challengeId,
  }) async {
    final response = await _client.post(
      '$_baseUrl/auth/verification/verify',
      authenticated: false,
      body: <String, dynamic>{
        'identifier': identifier.trim(),
        'otp': otp.trim(),
        'code': otp.trim(),
        if (challengeId != null && challengeId.trim().isNotEmpty)
          'challenge_id': challengeId.trim(),
      },
    );

    final data = _unwrapDataMap(response);
    return OtpVerifyPayload(
      verified: data['verified'] == true,
      nextStep: _nonEmptyString(data['next_step']) ?? 'CUSTOMER_ACTIVE',
      accountStatus: _nonEmptyString(data['account_status']) ?? 'ACTIVE',
      resetGrant: _nonEmptyString(data['reset_grant']),
    );
  }

  /// Resends an account verification OTP challenge and returns the new `challenge_id`.
  Future<String?> resendOtp({
    required String identifier,
    String? challengeId,
  }) async {
    final trimmedChallengeId = challengeId?.trim();
    if (trimmedChallengeId != null && trimmedChallengeId.isNotEmpty) {
      final response = await _client.post(
        '$_baseUrl/otp/challenges/${Uri.encodeComponent(trimmedChallengeId)}/resend',
        authenticated: false,
        body: <String, dynamic>{'identifier': identifier.trim()},
      );
      final data = _unwrapDataMap(response);
      return _nonEmptyString(data['challenge_id']) ?? trimmedChallengeId;
    }

    final response = await _client.post(
      '$_baseUrl/auth/verification/send',
      authenticated: false,
      body: <String, dynamic>{
        'purpose': 'ACCOUNT_VERIFICATION',
        'identifier': identifier.trim(),
      },
    );
    final data = _unwrapDataMap(response);
    return _nonEmptyString(data['challenge_id']);
  }

  /// Requests a password recovery OTP via `POST /auth/forgot-password`.
  Future<void> requestPasswordReset({required String identifier}) async {
    await _client.post(
      '$_baseUrl/auth/forgot-password',
      authenticated: false,
      body: <String, dynamic>{'identifier': identifier.trim()},
    );
  }

  /// Verifies a password reset OTP via `POST /auth/password/verify-otp` and returns `reset_grant`.
  Future<String> verifyPasswordResetOtp({
    required String identifier,
    required String otp,
  }) async {
    final response = await _client.post(
      '$_baseUrl/auth/password/verify-otp',
      authenticated: false,
      body: <String, dynamic>{
        'identifier': identifier.trim(),
        'otp': otp.trim(),
        'code': otp.trim(),
      },
    );

    final data = _unwrapDataMap(response);
    final grant = _nonEmptyString(data['reset_grant']);
    if (grant == null) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_RESET_GRANT',
        message: 'Token pemulihan kata sandi tidak ditemukan.',
      );
    }
    return grant;
  }

  /// Completes password recovery via `POST /auth/reset-password`.
  Future<void> resetPassword({
    required String resetGrant,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _client.post(
      '$_baseUrl/auth/reset-password',
      authenticated: false,
      body: <String, dynamic>{
        'reset_grant': resetGrant.trim(),
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
  }

  /// Previews a Worker or Staff invitation via `GET /invitations/{token}/preview`.
  Future<WorkerInvitationPreview> previewInvitation(String token) async {
    final cleanToken =
        InvitationTokenHelper.extractInvitationToken(token) ?? token.trim();
    if (cleanToken.isEmpty) {
      throw const ApiException(
        statusCode: 422,
        code: 'IDENTITY_INVALID_INPUT',
        message: 'Token undangan wajib disertakan.',
      );
    }

    final response = await _client.get(
      '$_baseUrl/invitations/${Uri.encodeComponent(cleanToken)}/preview',
      authenticated: false,
    );
    final data = _unwrapDataMap(response);
    return WorkerInvitationPreview.fromBackendJson(
      data,
      fallbackToken: cleanToken,
    );
  }

  /// Accepts a Worker or Staff invitation via `POST /invitations/{token}/accept`.
  ///
  /// When [autoLogin] is `true` for a `WORKER` invitation and [email] is known (or
  /// returned), performs `POST /auth/login` so the returned [AuthLoginPayload] holds
  /// an active Bearer token.
  Future<AuthLoginPayload> acceptInvitation({
    required String token,
    required String password,
    String? email,
    String? displayName,
    String? phone,
    String? gender,
    String? birthDate,
    bool? sopAgreed,
    bool autoLogin = true,
  }) async {
    final cleanToken =
        InvitationTokenHelper.extractInvitationToken(token) ?? token.trim();
    final response = await _client.post(
      '$_baseUrl/invitations/${Uri.encodeComponent(cleanToken)}/accept',
      authenticated: false,
      body: <String, dynamic>{
        'password': password,
        if (displayName != null && displayName.trim().isNotEmpty)
          'display_name': displayName.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (gender != null && gender.trim().isNotEmpty) 'gender': gender.trim(),
        if (birthDate != null && birthDate.trim().isNotEmpty)
          'birth_date': birthDate.trim(),
        if (sopAgreed != null) 'sop_agreed': sopAgreed,
      },
    );

    final data = _unwrapDataMap(response);
    final kind = (_nonEmptyString(data['kind']) ?? 'WORKER').toUpperCase();
    final directToken = _nonEmptyString(data['token']);
    if (directToken != null) {
      await _tokenStorage.saveToken(directToken);
      return AuthLoginPayload(
        token: directToken,
        user: AppUser.fromBackendJson(
          data,
          fallbackRole: kind == 'STAFF' ? ServioRole.guest : ServioRole.worker,
        ),
        rawRoleCode: kind == 'STAFF' ? 'STAFF' : 'WORKER_TECHNICIAN',
      );
    }

    final resolvedEmail = email?.trim();
    if (autoLogin &&
        kind != 'STAFF' &&
        resolvedEmail != null &&
        resolvedEmail.isNotEmpty) {
      return login(identifier: resolvedEmail, password: password);
    }

    return AuthLoginPayload(
      token: '',
      user: AppUser(
        id: _nonEmptyString(data['user_id']) ?? '',
        name: displayName?.trim().isNotEmpty == true
            ? displayName!.trim()
            : 'Teknisi',
        email: resolvedEmail ?? '',
        phone: phone?.trim() ?? '',
        role: ServioRole.worker,
        isVerified: true,
      ),
      rawRoleCode: kind == 'STAFF' ? 'STAFF' : 'WORKER_TECHNICIAN',
    );
  }

  /// Changes the authenticated user's password via `POST /auth/password/change`.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    String? confirmPassword,
  }) async {
    await _client.post(
      '$_baseUrl/auth/password/change',
      body: <String, dynamic>{
        'current_password': currentPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword ?? newPassword,
      },
    );
  }

  /// Lists active device sessions via `GET /auth/sessions`.
  Future<List<DeviceSessionModel>> listSessions() async {
    final response = await _client.get('$_baseUrl/auth/sessions');
    final data = _unwrapDataMap(response);
    final rawItems = data['items'];
    if (rawItems is! List) {
      return const [];
    }

    return rawItems.whereType<Map<String, dynamic>>().map((item) {
      return DeviceSessionModel(
        id: _nonEmptyString(item['id']) ?? '',
        deviceName: _nonEmptyString(item['device_name']) ?? 'Perangkat SERVIO',
        ipAddress: _nonEmptyString(item['created_ip']) ?? '-',
        lastActiveLabel:
            _nonEmptyString(item['last_seen_at']) ??
            _nonEmptyString(item['created_at']) ??
            '-',
        isCurrent: item['current'] == true,
      );
    }).toList();
  }

  /// Revokes a specific active device session via `DELETE /auth/sessions/{id}`.
  Future<void> revokeSession(String sessionId) async {
    await _client.delete(
      '$_baseUrl/auth/sessions/${Uri.encodeComponent(sessionId.trim())}',
    );
  }

  /// Logs out the active session via `POST /auth/logout` and clears stored token.
  Future<void> logout() async {
    try {
      await _client.post('$_baseUrl/auth/logout');
    } finally {
      await _tokenStorage.clearToken();
    }
  }

  /// Logs out all sessions via `POST /auth/logout-all` and clears stored token.
  Future<void> logoutAll() async {
    try {
      await _client.post('$_baseUrl/auth/logout-all');
    } finally {
      await _tokenStorage.clearToken();
    }
  }

  /// Loads the authenticated user's profile via `GET /profiles/me`.
  Future<AppUser> fetchMyProfile({
    ServioRole fallbackRole = ServioRole.customer,
  }) async {
    final response = await _client.get('$_baseUrl/profiles/me');
    final data = _unwrapDataMap(response);
    return AppUser.fromBackendJson(data, fallbackRole: fallbackRole);
  }

  /// Updates editable profile metadata via `PATCH /profiles/me` (never mutates NIK).
  Future<AppUser> updateMyProfile({
    required String displayName,
    String? phone,
    String? bio,
    String? gender,
    String? birthDate,
    String? emergencyContact,
    bool clearAvatar = false,
    ServioRole fallbackRole = ServioRole.customer,
  }) async {
    final body = <String, dynamic>{
      'display_name': displayName.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (bio != null) 'bio': bio.trim(),
      if (gender != null && gender.trim().isNotEmpty) 'gender': gender.trim(),
      if (birthDate != null && birthDate.trim().isNotEmpty)
        'birth_date': birthDate.trim(),
      if (emergencyContact != null)
        'emergency_contact': emergencyContact.trim(),
      if (clearAvatar) 'clear_avatar': true,
    };

    final response = await _client.patch('$_baseUrl/profiles/me', body: body);
    final data = _unwrapDataMap(response);
    return AppUser.fromBackendJson(data, fallbackRole: fallbackRole);
  }

  /// Uploads a profile avatar via multipart `POST /profiles/me/avatar` using field `'file'`.
  Future<String> uploadAvatar({
    required List<int> bytes,
    required String filename,
  }) async {
    final response = await _client.multipartPost(
      '$_baseUrl/profiles/me/avatar',
      fields: const {},
      fileField: 'file',
      fileBytes: bytes,
      fileName: filename,
    );
    final data = _unwrapDataMap(response);
    return _nonEmptyString(data['photo_url']) ?? '';
  }

  /// Permanently submits 16-digit Customer NIK via `POST /identity/customer/nik`.
  Future<String> submitCustomerNik(String nik) async {
    final response = await _client.post(
      '$_baseUrl/identity/customer/nik',
      body: <String, dynamic>{'nik': nik.trim()},
    );
    final data = _unwrapDataMap(response);
    return _nonEmptyString(data['nik_masked']) ?? nik.trim();
  }

  Map<String, dynamic> _unwrapDataMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return response;
  }

  Map<String, dynamic>? _asMap(Object? value) {
    return value is Map<String, dynamic> ? value : null;
  }

  String? _extractRawRole(Map<String, dynamic> data) {
    final activeRole = _asMap(data['activeRole']) ?? _asMap(data['active_context']);
    final userMap = _asMap(data['user']);
    return _nonEmptyString(data['role']) ??
        _nonEmptyString(activeRole?['role']) ??
        _nonEmptyString(activeRole?['code']) ??
        _nonEmptyString(userMap?['role']);
  }

  String? _nonEmptyString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }
}
