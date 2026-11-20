import 'package:smacredit/client/models/recommended_videos_model.dart';

class ForYouPlaylistsResponse {
  final bool success;
  final List<ForYouPlaylist> data;

  ForYouPlaylistsResponse({
    required this.success,
    required this.data,
  });

  factory ForYouPlaylistsResponse.fromJson(Map<String, dynamic> json) {
    return ForYouPlaylistsResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List)
          .map((i) => ForYouPlaylist.fromJson(i))
          .toList(),
    );
  }
}

class ForYouPlaylist {
  final String key;
  final String title;
  final String? description;
  final List<Video> tracks;

  ForYouPlaylist({
    required this.key,
    required this.title,
    this.description,
    required this.tracks,
  });

  factory ForYouPlaylist.fromJson(Map<String, dynamic> json) {
    return ForYouPlaylist(
      key: json['key'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      tracks: (json['tracks'] as List? ?? const [])
          .map((i) => Video.fromJson(i))
          .toList(),
    );
  }
}
