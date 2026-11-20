import 'package:smacredit/src/models/UserModel.dart';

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
  final DateTime? lastLoginDate;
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
    this.member,this.lastLoginDate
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

        lastLoginDate: json['last_login_at'] != null ? DateTime.parse(json['last_login_at']) : null,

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

