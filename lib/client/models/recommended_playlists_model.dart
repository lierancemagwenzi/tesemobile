import '../../src/content-creator/models/channel_model.dart';

class RecommendedPlaylistsResponse {
  final bool success;
  final List<Playlist> data;
  final Pagination pagination;

  RecommendedPlaylistsResponse({
    required this.success,
    required this.data,
    required this.pagination,
  });

  factory RecommendedPlaylistsResponse.fromJson(Map<String, dynamic> json) {
    return RecommendedPlaylistsResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => Playlist.fromJson(i)).toList(),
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