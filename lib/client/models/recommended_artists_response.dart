import 'package:smacredit/src/models/UserModel.dart';

class RecommendedArtistsResponse {
  final bool success;
  final List<User> data;
  final Pagination pagination;

  RecommendedArtistsResponse({
    required this.success,
    required this.data,
    required this.pagination,
  });

  factory RecommendedArtistsResponse.fromJson(Map<String, dynamic> json) {
    return RecommendedArtistsResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => User.fromJson(i)).toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}



class Pagination {
  final int total;
  final int currentPage;
  final int totalPages;
  final bool hasNextPage;

  Pagination({
    required this.total,
    required this.currentPage,
    required this.totalPages,
    required this.hasNextPage,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      total: json['total'] ?? 0,
      currentPage: json['currentPage'] ?? 1,
      totalPages: json['totalPages'] ?? 1,
      hasNextPage: json['hasNextPage'] ?? false,
    );
  }
}