import 'dart:convert';
import 'package:smacredit/src/models/UserModel.dart';

class ManagedAccountsModel {
  final bool success;
  final List<ManagedAccountAssignment> data;

  ManagedAccountsModel({
    required this.success,
    required this.data,
  });

  factory ManagedAccountsModel.fromJson(Map<String, dynamic> json) {
    return ManagedAccountsModel(
      success: json['success'] ?? false,
      data: json['data'] != null
          ? List<ManagedAccountAssignment>.from(
          json['data'].map((x) => ManagedAccountAssignment.fromJson(x)))
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'data': List<dynamic>.from(data.map((x) => x.toJson())),
  };
}

class ManagedAccountAssignment {
  final int id;
  final int creatorId;
  final int memberId;
  final String role;
  final String status;
  final DateTime? reminderSentAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final User? creator;

  ManagedAccountAssignment({
    required this.id,
    required this.creatorId,
    required this.memberId,
    required this.role,
    required this.status,
    this.reminderSentAt,
    this.createdAt,
    this.updatedAt,
    this.creator,
  });

  factory ManagedAccountAssignment.fromJson(Map<String, dynamic> json) {
    return ManagedAccountAssignment(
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
      creator: json['creator'] != null ? User.fromJson(json['creator']) : null,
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
    'creator': creator?.toJson(),
  };
}

