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
    this.organizationName,
    this.loyaltyTier,
    this.nik,
    this.gender,
    this.birthDate,
    this.bio,
    this.emergencyContact,
    this.avatarLabel,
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
  final String? organizationName;
  final String? loyaltyTier;
  final String? nik;
  final String? gender;
  final String? birthDate;
  final String? bio;
  final String? emergencyContact;
  final String? avatarLabel;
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
    String? organizationName,
    String? loyaltyTier,
    String? nik,
    String? gender,
    String? birthDate,
    String? bio,
    String? emergencyContact,
    String? avatarLabel,
    bool clearAvatarLabel = false,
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
      organizationName: organizationName ?? this.organizationName,
      loyaltyTier: loyaltyTier ?? this.loyaltyTier,
      nik: nik ?? this.nik,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      bio: bio ?? this.bio,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      avatarLabel: clearAvatarLabel ? null : (avatarLabel ?? this.avatarLabel),
      ktpFileLabel: ktpFileLabel ?? this.ktpFileLabel,
      kycAddress: kycAddress ?? this.kycAddress,
      googleLinked: googleLinked ?? this.googleLinked,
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
      if (organizationName != null) 'organizationName': organizationName,
      if (loyaltyTier != null) 'loyaltyTier': loyaltyTier,
      if (nik != null) 'nik': nik,
      if (gender != null) 'gender': gender,
      if (birthDate != null) 'birthDate': birthDate,
      if (bio != null) 'bio': bio,
      if (emergencyContact != null) 'emergencyContact': emergencyContact,
      if (avatarLabel != null) 'avatarLabel': avatarLabel,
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
      organizationName: json['organizationName'] as String?,
      loyaltyTier: json['loyaltyTier'] as String?,
      nik: json['nik'] as String?,
      gender: json['gender'] as String?,
      birthDate: json['birthDate'] as String?,
      bio: json['bio'] as String?,
      emergencyContact: json['emergencyContact'] as String?,
      avatarLabel: json['avatarLabel'] as String?,
      ktpFileLabel: json['ktpFileLabel'] as String?,
      kycAddress: json['kycAddress'] as String?,
      googleLinked: json['googleLinked'] as bool? ?? false,
    );
  }
}
