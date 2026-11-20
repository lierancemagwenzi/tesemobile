import 'dart:convert';

class MemberInviteResponse {
  final bool success;
  final InviteDetails? data;

  MemberInviteResponse({
    required this.success,
    this.data,
  });

  factory MemberInviteResponse.fromJson(Map<String, dynamic> json) {
    return MemberInviteResponse(
      success: json['success'] ?? false,
      data: json['data'] != null ? InviteDetails.fromJson(json['data']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'data': data?.toJson(),
  };
}

class InviteDetails {
  final int id;
  final String role;
  final String status;
  final int creatorId;
  final int memberId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  InviteDetails({
    required this.id,
    required this.role,
    required this.status,
    required this.creatorId,
    required this.memberId,
    this.createdAt,
    this.updatedAt,
  });

  factory InviteDetails.fromJson(Map<String, dynamic> json) {
    return InviteDetails(
      id: json['id'],
      role: json['role'] ?? '',
      status: json['status'] ?? 'pending',
      creatorId: json['creator_id'],
      memberId: json['member_id'],
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'status': status,
    'creator_id': creatorId,
    'member_id': memberId,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };
}