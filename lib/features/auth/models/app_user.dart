/// Supported user session roles in `servio_mobile`.
enum ServioRole {
  guest,
  customer,
  worker;

  /// Parses a persisted role string, defaulting to [ServioRole.guest].
  static ServioRole fromStorageName(String? value) {
    return switch (value) {
      'customer' => ServioRole.customer,
      'worker' => ServioRole.worker,
      _ => ServioRole.guest,
    };
  }

  /// Parses an identity-service role code (`CUSTOMER`, `WORKER_TECHNICIAN`) to a mobile [ServioRole].
  static ServioRole? parseBackendRole(String? rawRole) {
    final normalized = rawRole?.trim().toUpperCase();
    return switch (normalized) {
      'CUSTOMER' => ServioRole.customer,
      'WORKER_TECHNICIAN' || 'WORKER' => ServioRole.worker,
      _ => null,
    };
  }
}

/// Immutable user profile model for active Customer and Worker sessions.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.isVerified,
    this.employeeId,
    this.organizationId,
    this.organizationName,
    this.loyaltyTier,
    this.nik,
    this.gender,
    this.birthDate,
    this.bio,
    this.emergencyContact,
    this.avatarLabel,
    this.avatarUrl,
    this.ktpFileLabel,
    this.kycAddress,
    this.googleLinked = false,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final ServioRole role;
  final bool isVerified;
  final String? employeeId;
  final String? organizationId;
  final String? organizationName;
  final String? loyaltyTier;
  final String? nik;
  final String? gender;
  final String? birthDate;
  final String? bio;
  final String? emergencyContact;
  final String? avatarLabel;
  final String? avatarUrl;
  final String? ktpFileLabel;
  final String? kycAddress;
  final bool googleLinked;

  /// Creates a copy of this user with updated optional fields.
  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    ServioRole? role,
    bool? isVerified,
    String? employeeId,
    String? organizationId,
    String? organizationName,
    String? loyaltyTier,
    String? nik,
    String? gender,
    String? birthDate,
    String? bio,
    String? emergencyContact,
    String? avatarLabel,
    bool clearAvatarLabel = false,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    String? ktpFileLabel,
    String? kycAddress,
    bool? googleLinked,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      employeeId: employeeId ?? this.employeeId,
      organizationId: organizationId ?? this.organizationId,
      organizationName: organizationName ?? this.organizationName,
      loyaltyTier: loyaltyTier ?? this.loyaltyTier,
      nik: nik ?? this.nik,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      bio: bio ?? this.bio,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      avatarLabel: clearAvatarLabel ? null : (avatarLabel ?? this.avatarLabel),
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      ktpFileLabel: ktpFileLabel ?? this.ktpFileLabel,
      kycAddress: kycAddress ?? this.kycAddress,
      googleLinked: googleLinked ?? this.googleLinked,
    );
  }

  /// Maps an Identity Service payload (`/auth/login`, `/auth/me`, `/profiles/me`) to [AppUser].
  factory AppUser.fromBackendJson(
    Map<String, dynamic> json, {
    ServioRole fallbackRole = ServioRole.guest,
  }) {
    final userMap = _asMap(json['user']);
    final personalProfile =
        _asMap(json['personal_profile']) ??
        _asMap(json['personalProfile']) ??
        _asMap(userMap?['personal_profile']) ??
        _asMap(userMap?['personalProfile']);
    final activeRoleMap =
        _asMap(json['activeRole']) ?? _asMap(json['active_context']);
    final activeOrg =
        _asMap(json['activeOrganization']) ??
        _asMap(json['active_organization']);

    final rawRole = _firstNonEmpty([
      json['role'],
      activeRoleMap?['role'],
      activeRoleMap?['code'],
      userMap?['role'],
    ]);
    final resolvedRole = rawRole != null
        ? (ServioRole.parseBackendRole(rawRole) ?? ServioRole.guest)
        : fallbackRole;

    final rawStatus = _firstNonEmpty([
      json['status'],
      json['account_status'],
      userMap?['status'],
    ]);
    final isVerified = rawStatus != null
        ? rawStatus.toUpperCase() == 'ACTIVE'
        : (json['emailVerified'] == true ||
              json['email_verified'] == true ||
              json['email_otp_verified'] == true);

    return AppUser(
      id: _firstNonEmpty([json['id'], userMap?['id']]) ?? '',
      name:
          _firstNonEmpty([
            json['fullName'],
            json['full_name'],
            json['name'],
            json['display_name'],
            userMap?['fullName'],
            userMap?['name'],
            personalProfile?['displayName'],
            personalProfile?['legalName'],
          ]) ??
          'Pengguna SERVIO',
      email: _firstNonEmpty([json['email'], userMap?['email']]) ?? '',
      phone:
          _firstNonEmpty([
            json['phone'],
            json['phone_e164'],
            userMap?['phone'],
            userMap?['phone_e164'],
          ]) ??
          '',
      role: resolvedRole,
      isVerified: isVerified,
      employeeId: _firstNonEmpty([
        json['employeeId'],
        json['employee_id'],
        userMap?['employeeId'],
        userMap?['employee_id'],
      ]),
      organizationId: _firstNonEmpty([
        activeOrg?['id'],
        json['organization_id'],
        json['organizationId'],
        userMap?['organization_id'],
        userMap?['organizationId'],
      ]),
      organizationName: _firstNonEmpty([
        activeOrg?['name'],
        activeOrg?['brandName'],
        activeOrg?['legalName'],
        json['organizationName'],
        json['organization_name'],
      ]),
      nik: _firstNonEmpty([json['nik'], json['nik_raw'], json['nik_masked']]),
      gender: _firstNonEmpty([
        json['gender'],
        personalProfile?['gender'],
        userMap?['gender'],
      ]),
      birthDate: _firstNonEmpty([
        json['birth_date'],
        json['birthDate'],
        json['date_of_birth'],
        personalProfile?['dateOfBirth'],
        userMap?['birth_date'],
      ]),
      bio: _firstNonEmpty([
        json['bio'],
        personalProfile?['bio'],
        userMap?['bio'],
      ]),
      emergencyContact: _firstNonEmpty([
        json['emergency_contact'],
        json['emergencyContact'],
        personalProfile?['emergency_contact'],
        personalProfile?['emergencyContact'],
        userMap?['emergency_contact'],
      ]),
      avatarUrl: _firstNonEmpty([
        json['photo_url'],
        json['avatarUrl'],
        json['avatar'],
        personalProfile?['avatar'],
        userMap?['avatarUrl'],
        userMap?['avatar'],
      ]),
    );
  }

  /// Serializes user fields for local `SharedPreferences` session persistence.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role.name,
      'isVerified': isVerified,
      if (employeeId != null) 'employeeId': employeeId,
      if (organizationId != null) 'organizationId': organizationId,
      if (organizationName != null) 'organizationName': organizationName,
      if (loyaltyTier != null) 'loyaltyTier': loyaltyTier,
      if (nik != null) 'nik': nik,
      if (gender != null) 'gender': gender,
      if (birthDate != null) 'birthDate': birthDate,
      if (bio != null) 'bio': bio,
      if (emergencyContact != null) 'emergencyContact': emergencyContact,
      if (avatarLabel != null) 'avatarLabel': avatarLabel,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (ktpFileLabel != null) 'ktpFileLabel': ktpFileLabel,
      if (kycAddress != null) 'kycAddress': kycAddress,
      if (googleLinked) 'googleLinked': googleLinked,
    };
  }

  /// Restores an [AppUser] from persisted JSON data, returning `null` if invalid.
  static AppUser? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final email = json['email'];
    final phone = json['phone'];
    if (id is! String ||
        name is! String ||
        email is! String ||
        phone is! String) {
      return null;
    }

    return AppUser(
      id: id,
      name: name,
      email: email,
      phone: phone,
      role: ServioRole.fromStorageName(json['role'] as String?),
      isVerified: json['isVerified'] as bool? ?? false,
      employeeId: json['employeeId'] as String?,
      organizationId: json['organizationId'] as String?,
      organizationName: json['organizationName'] as String?,
      loyaltyTier: json['loyaltyTier'] as String?,
      nik: json['nik'] as String?,
      gender: json['gender'] as String?,
      birthDate: json['birthDate'] as String?,
      bio: json['bio'] as String?,
      emergencyContact: json['emergencyContact'] as String?,
      avatarLabel: json['avatarLabel'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      ktpFileLabel: json['ktpFileLabel'] as String?,
      kycAddress: json['kycAddress'] as String?,
      googleLinked: json['googleLinked'] as bool? ?? false,
    );
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    return value is Map<String, dynamic> ? value : null;
  }

  static String? _firstNonEmpty(List<Object?> candidates) {
    for (final item in candidates) {
      if (item is String && item.trim().isNotEmpty) {
        return item.trim();
      }
    }
    return null;
  }
}
