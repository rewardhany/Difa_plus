/// Entity: UserAccount
/// Dipakai pada UC-01 (Register Account) dan UC-02 (Login).
library;

enum UserRole { mahasiswa, pendamping, uld }

extension UserRoleX on UserRole {
  String get label {
    switch (this) {
      case UserRole.mahasiswa:
        return 'Mahasiswa';
      case UserRole.pendamping:
        return 'Pendamping';
      case UserRole.uld:
        return 'ULD';
    }
  }

  static UserRole fromString(String value) {
    final normalized = value.trim().toLowerCase();
    return UserRole.values.firstWhere(
      (role) => role.name == normalized,
      orElse: () => UserRole.mahasiswa,
    );
  }
}

class UserAccount {
  final String uid;
  final String email;
  final String fullName;
  final UserRole role;
  final DateTime createdAt;

  /// Data profil tambahan (opsional).
  final String? phone;
  final String? avatarId;
  final String? photoBase64;
  final String? major;
  final String? cohort;
  final String? bio;

  const UserAccount({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.role,
    required this.createdAt,
    this.phone,
    this.avatarId,
    this.photoBase64,
    this.major,
    this.cohort,
    this.bio,
  });

  bool get hasPhone => phone != null && phone!.trim().isNotEmpty;

  UserAccount copyWith({
    String? fullName,
    String? phone,
    String? avatarId,
    String? photoBase64,
    bool clearPhoto = false,
    String? major,
    String? cohort,
    String? bio,
  }) {
    return UserAccount(
      uid: uid,
      email: email,
      fullName: fullName ?? this.fullName,
      role: role,
      createdAt: createdAt,
      phone: phone ?? this.phone,
      avatarId: avatarId ?? this.avatarId,
      photoBase64: clearPhoto ? null : (photoBase64 ?? this.photoBase64),
      major: major ?? this.major,
      cohort: cohort ?? this.cohort,
      bio: bio ?? this.bio,
    );
  }

  factory UserAccount.create({
    required String uid,
    required String email,
    required String fullName,
    required UserRole role,
    String? phone,
  }) {
    return UserAccount(
      uid: uid,
      email: email,
      fullName: fullName,
      role: role,
      createdAt: DateTime.now(),
      phone: phone,
    );
  }

  factory UserAccount.fromMap(String uid, Map<String, dynamic> map) {
    return UserAccount(
      uid: uid,
      email: map['email'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      role: UserRoleX.fromString(map['role'] as String? ?? 'mahasiswa'),
      phone: map['phone'] as String?,
      avatarId: map['avatarId'] as String?,
      photoBase64: map['photoBase64'] as String?,
      major: map['major'] as String?,
      cohort: map['cohort'] as String?,
      bio: map['bio'] as String?,
      createdAt: (map['createdAt'] is DateTime)
          ? map['createdAt'] as DateTime
          : DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
              DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'fullName': fullName,
      'role': role.name,
      'createdAt': createdAt.toIso8601String(),
      if (phone != null && phone!.isNotEmpty) 'phone': phone,
      if (avatarId != null && avatarId!.isNotEmpty) 'avatarId': avatarId,
      if (photoBase64 != null && photoBase64!.isNotEmpty)
        'photoBase64': photoBase64,
      if (major != null && major!.isNotEmpty) 'major': major,
      if (cohort != null && cohort!.isNotEmpty) 'cohort': cohort,
      if (bio != null && bio!.isNotEmpty) 'bio': bio,
    };
  }
}