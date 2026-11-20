import '../../src/content-creator/models/channel_model.dart';

class RecommendedChannelsResponse {
  final bool success;
  final List<Channel> data;
  final Pagination pagination;

  RecommendedChannelsResponse({
    required this.success,
    required this.data,
    required this.pagination,
  });

  factory RecommendedChannelsResponse.fromJson(Map<String, dynamic> json) {
    return RecommendedChannelsResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => Channel.fromJson(i)).toList(),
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