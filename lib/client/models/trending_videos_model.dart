import 'package:smacredit/src/models/UserModel.dart';

import '../../src/content-creator/models/channel_model.dart';

class TrendingVideosResponse {
  final bool success;
  final List<Video> data;
  final Meta meta;

  TrendingVideosResponse({
    required this.success,
    required this.data,
    required this.meta,
  });

  factory TrendingVideosResponse.fromJson(Map<String, dynamic> json) {
    return TrendingVideosResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => Video.fromJson(i)).toList(),
      meta: Meta.fromJson(json['meta'] ?? const {}),
    );
  }
}

class Video {
  final int id;
  final String title;
  final String description;
  final String output;
  final String? thumbnailUrl;
  final String? trailer;
  final String? contentRating;
  final String accessType;
  final double viewRate;
  final int durationSeconds;
  final String resolutionMax;
  final int viewCount;
  final double? price;
  final String? currency;
  final User? artist;
  final Channel channel;
  final Playlist? playlist;
  final String createdAt;
  final int growthScore;
  final int weeklyViews;
  final int weeklyLikes;

  bool get isPremium => accessType == 'paid';

  Video({
    required this.id,
    required this.title,
    required this.description,
    required this.output,
    this.thumbnailUrl,
    this.trailer,
    this.contentRating,
    required this.accessType,
    required this.viewRate,
    required this.durationSeconds,
    required this.resolutionMax,
    required this.viewCount,
    this.price,
    this.currency,
    this.artist,
    required this.channel,
    this.playlist,
    required this.createdAt,
    required this.growthScore,
    required this.weeklyViews,
    required this.weeklyLikes,
  });

  factory Video.fromJson(Map<String, dynamic> json) {
    return Video(
      id: json['id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      output: json['output'] ?? '',
      thumbnailUrl: json['thumbnail_url'],
      trailer: json['trailer'],
      contentRating: json['content_rating'],
      accessType: json['access_type'] ?? 'free',
      viewRate: (json['view_rate'] ?? 0.0).toDouble(),
      durationSeconds: json['duration_seconds'] ?? 0,
      resolutionMax: json['resolution_max'] ?? '',
      viewCount: json['view_count'] ?? 0,
      price: double.tryParse(json['price']?.toString() ?? ''),
      currency: json['currency'],
      artist: json['artist'] != null ? User.fromJson(json['artist']) : null,
      channel: Channel.fromJson(json['channel']),
      playlist:
          json['playlist'] != null ? Playlist.fromJson(json['playlist']) : null,
      createdAt: json['createdAt'] ?? '',
      growthScore: json['growth_score'] ?? 0,
      weeklyViews: json['weekly_views'] ?? 0,
      weeklyLikes: json['weekly_likes'] ?? 0,
    );
  }
}

class Meta {
  final int windowDays;

  Meta({required this.windowDays});

  factory Meta.fromJson(Map<String, dynamic> json) {
    return Meta(windowDays: json['window_days'] ?? 7);
  }
}
