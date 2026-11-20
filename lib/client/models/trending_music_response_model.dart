import 'package:smacredit/client/models/recommended_videos_model.dart';

class TrendingMusicResponse {
  final bool success;
  final List<Video> data;
  final Meta meta;

  TrendingMusicResponse({
    required this.success,
    required this.data,
    required this.meta,
  });

  factory TrendingMusicResponse.fromJson(Map<String, dynamic> json) {
    return TrendingMusicResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => Video.fromJson(i)).toList(),
      meta: Meta.fromJson(json['meta']),
    );
  }
}



class Meta {
  final int windowDays;
  final String? source;

  Meta({required this.windowDays, this.source});

  factory Meta.fromJson(Map<String, dynamic> json) {
    return Meta(
      windowDays: json['window_days'] ?? 7,
      source: json['source'],
    );
  }
}

// meta.source tells us which tier of the fallback chain actually produced
// the results, so headers can honestly reflect what's being shown instead of
// always claiming "trending".
String trendingMusicGlobalHeader(String? source) {
  switch (source) {
    case 'trending_7d_global':
      return 'Trending This Week';
    case 'popular_global':
      return 'Popular Globally';
    default:
      return 'Trending Globally';
  }
}

String trendingMusicCountryHeader(String? source) {
  switch (source) {
    case 'trending_7d_country':
      return 'Trending Near You';
    case 'popular_country':
      return 'Popular Near You';
    case 'trending_7d_global':
      return 'Trending Globally';
    case 'popular_global':
      return 'Popular Globally';
    default:
      return 'Trending Near You';
  }
}