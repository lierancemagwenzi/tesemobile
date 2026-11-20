import 'package:smacredit/client/models/recently_played_videos_model.dart';
import 'package:smacredit/src/models/UserModel.dart';

class RecommendedCreatorsResponse {
  final bool success;
  final List<User> data; // Using your existing User model
  final Pagination pagination;

  RecommendedCreatorsResponse({
    required this.success,
    required this.data,
    required this.pagination,
  });

  factory RecommendedCreatorsResponse.fromJson(Map<String, dynamic> json) {
    return RecommendedCreatorsResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => User.fromJson(i)).toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}