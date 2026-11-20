import 'package:smacredit/client/models/recently_played_videos_model.dart';

import '../../src/content-creator/models/channel_model.dart';

class RecommendedAlbumsResponse {
  final bool success;
  final List<Playlist> data; // Reusing your existing Playlist model
  final Pagination pagination;

  RecommendedAlbumsResponse({
    required this.success,
    required this.data,
    required this.pagination,
  });

  factory RecommendedAlbumsResponse.fromJson(Map<String, dynamic> json) {
    return RecommendedAlbumsResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => Playlist.fromJson(i)).toList(),
      pagination: Pagination.fromJson(json['pagination']),
    );
  }
}