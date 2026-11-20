
class CreatorMemberResponse {
  final bool success;
  final List<TeamMemberAssignment> data;

  CreatorMemberResponse({
    required this.success,
    required this.data,
  });

  factory CreatorMemberResponse.fromJson(Map<String, dynamic> json) {
    return CreatorMemberResponse(
      success: json['success'] ?? false,
      data: json['data'] != null
          ? List<TeamMemberAssignment>.from(
          json['data'].map((x) => TeamMemberAssignment.fromJson(x)))
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'data': List<dynamic>.from(data.map((x) => x.toJson())),
  };
}

class TeamMemberAssignment {
  final int id;
  final int creatorId;
  final int memberId;
  final String role;
  final String status;
  final DateTime? reminderSentAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final User? member;

  TeamMemberAssignment({
    required this.id,
    required this.creatorId,
    required this.memberId,
    required this.role,
    required this.status,
    this.reminderSentAt,
    this.createdAt,
    this.updatedAt,
    this.member,
  });

  factory TeamMemberAssignment.fromJson(Map<String, dynamic> json) {
    return TeamMemberAssignment(
      id: json['id'],
      creatorId: json['creator_id'],
      memberId: json['member_id'],
      role: json['role'] ?? '',
      status: json['status'] ?? '',
      reminderSentAt: json['reminder_sent_at'] != null
          ? DateTime.parse(json['reminder_sent_at'])
          : null,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
      member: json['member'] != null ? User.fromJson(json['member']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'creator_id': creatorId,
    'member_id': memberId,
    'role': role,
    'status': status,
    'reminder_sent_at': reminderSentAt?.toIso8601String(),
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'member': member?.toJson(),
  };
}

class User {
  final int id;
  final String name;
  final String lastname;
  final String email;
  final String userType;
  final String role;
  final DateTime? emailVerifiedAt;
  final String phone;
  final String status;
  final String description;
  final bool receiveNotifications;
  final String nationality;
  final int nationalIdentificationTypeId;
  final String nationalIdentificationType;
  final String nationalIdentification;
  final String title;
  final String gender;
  final String slug;
  final bool monetizationEnabled;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;

  // Media endpoints & Nullable fields
  final String? nationalIdFront;
  final String? nationalIdBack;
  final String? proofOfResidence;
  final String? banner;
  final String? selfie;
  final String? deviceToken;
  final int? brandId;
  final int? communicationId;
  final String authProvider;
  final int? countryId;
  final String deletionReason;
  final int? roleId;

  User({
    required this.id,
    required this.name,
    required this.lastname,
    required this.email,
    required this.userType,
    required this.role,
    this.emailVerifiedAt,
    required this.phone,
    required this.status,
    required this.description,
    required this.receiveNotifications,
    required this.nationality,
    required this.nationalIdentificationTypeId,
    required this.nationalIdentificationType,
    required this.nationalIdentification,
    required this.title,
    required this.gender,
    required this.slug,
    required this.monetizationEnabled,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.nationalIdFront,
    this.nationalIdBack,
    this.proofOfResidence,
    this.banner,
    this.selfie,
    this.deviceToken,
    this.brandId,
    this.communicationId,
    required this.authProvider,
    this.countryId,
    required this.deletionReason,
    this.roleId,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name']?.toString().trim() ?? '',
      lastname: json['lastname']?.toString().trim() ?? '',
      email: json['email'] ?? '',
      userType: json['user_type'] ?? '',
      role: json['role'] ?? 'default',
      emailVerifiedAt: json['email_verified_at'] != null
          ? DateTime.parse(json['email_verified_at'])
          : null,
      phone: json['phone'] ?? '',
      status: json['status'] ?? '',
      description: json['description'] ?? '',
      receiveNotifications: json['receive_notifications'] is int
          ? json['receive_notifications'] == 1
          : (json['receive_notifications'] ?? false),
      nationality: json['nationality'] ?? '',
      nationalIdentificationTypeId: json['national_identification_type_id'] ?? 0,
      nationalIdentificationType: json['national_identification_type'] ?? '',
      nationalIdentification: json['national_identification'] ?? '',
      title: json['title'] ?? '',
      gender: json['gender'] ?? '',
      slug: json['slug'] ?? '',
      monetizationEnabled: json['monetization_enabled'] is int
          ? json['monetization_enabled'] == 1
          : (json['monetization_enabled'] ?? false),
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
      deletedAt: json['deletedAt'] != null ? DateTime.parse(json['deletedAt']) : null,

      // Handle cloud URLs safely
      nationalIdFront: json['national_id_front'],
      nationalIdBack: json['national_id_back'],
      proofOfResidence: json['proof_of_residence'],
      banner: json['banner'],
      selfie: json['selfie'],
      deviceToken: json['device_token'],
      brandId: json['brand_id'],
      communicationId: json['communication_id'],
      authProvider: json['auth_provider'] ?? 'local',
      countryId: json['country_id'],
      deletionReason: json['deletion_reason'] ?? '',
      roleId: json['role_id'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lastname': lastname,
    'email': email,
    'user_type': userType,
    'role': role,
    'email_verified_at': emailVerifiedAt?.toIso8601String(),
    'phone': phone,
    'status': status,
    'description': description,
    'receive_notifications': receiveNotifications,
    'nationality': nationality,
    'national_identification_type_id': nationalIdentificationTypeId,
    'national_identification_type': nationalIdentificationType,
    'national_identification': nationalIdentification,
    'title': title,
    'gender': gender,
    'slug': slug,
    'monetization_enabled': monetizationEnabled,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'deletedAt': deletedAt?.toIso8601String(),
    'national_id_front': nationalIdFront,
    'national_id_back': nationalIdBack,
    'proof_of_residence': proofOfResidence,
    'banner': banner,
    'selfie': selfie,
    'device_token': deviceToken,
    'brand_id': brandId,
    'communication_id': communicationId,
    'auth_provider': authProvider,
    'country_id': countryId,
    'deletion_reason': deletionReason,
    'role_id': roleId,
  };
}