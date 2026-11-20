import 'package:smacredit/src/content-creator/models/channel_model.dart';

class RecentlyPlayedVideosResponse {
  final bool success;
  final List<Video> data;
  final Pagination pagination;

  RecentlyPlayedVideosResponse({
    required this.success,
    required this.data,
    required this.pagination,
  });

  factory RecentlyPlayedVideosResponse.fromJson(Map<String, dynamic> json) {
    return RecentlyPlayedVideosResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => Video.fromJson(i)).toList(),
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