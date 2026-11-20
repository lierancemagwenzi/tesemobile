import 'dart:convert';
import 'package:smacredit/src/models/UserModel.dart';

class UserSearchResponse {
  final bool success;
  final List<User> data;

  UserSearchResponse({
    required this.success,
    required this.data,
  });

  factory UserSearchResponse.fromJson(Map<String, dynamic> json) {
    return UserSearchResponse(
      success: json['success'] ?? false,
      data: json['data'] != null
          ? List<User>.from(json['data'].map((x) => User.fromJson(x)))
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'data': List<dynamic>.from(data.map((x) => x.toJson())),
  };
}

