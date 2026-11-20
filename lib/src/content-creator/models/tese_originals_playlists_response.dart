import 'channel_model.dart';

class PlaylistResponse {
  final int total;
  final int page;
  final int totalPages;
  final List<Playlist> playlists;

  PlaylistResponse({
    required this.total,
    required this.page,
    required this.totalPages,
    required this.playlists,
  });

  factory PlaylistResponse.fromJson(Map<String, dynamic> json) {
    return PlaylistResponse(
      total: json['total'] ?? 0,
      page: json['page'] ?? 1,
      totalPages: json['total_pages'] ?? 1,
      playlists: json['playlists'] != null
          ? List<Playlist>.from(
        json['playlists'].map((x) => Playlist.fromJson(x)),
      )
          : [],
    );
  }


}