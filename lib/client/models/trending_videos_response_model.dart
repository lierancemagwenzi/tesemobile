import '../../src/content-creator/models/channel_model.dart';

class TrendingVideosResponse {
  final bool success;
  final TrendingData data;
  final Meta meta;

  TrendingVideosResponse({
    required this.success,
    required this.data,
    required this.meta,
  });

  factory TrendingVideosResponse.fromJson(Map<String, dynamic> json) {
    return TrendingVideosResponse(
      success: json['success'] ?? false,
      data: TrendingData.fromJson(json['data']),
      meta: Meta.fromJson(json['meta']),
    );
  }
}

class TrendingData {
  final List<Video> trendingInCountry;
  final List<Video> trendingGlobally;

  TrendingData({
    required this.trendingInCountry,
    required this.trendingGlobally,
  });

  factory TrendingData.fromJson(Map<String, dynamic> json) {
    return TrendingData(
      trendingInCountry: (json['trending_in_country'] as List)
          .map((i) => Video.fromJson(i))
          .toList(),
      trendingGlobally: (json['trending_globally'] as List)
          .map((i) => Video.fromJson(i))
          .toList(),
    );
  }
}



class Meta {
  final int windowDays;
  final String? country;

  Meta({required this.windowDays, this.country});

  factory Meta.fromJson(Map<String, dynamic> json) {
    return Meta(
      windowDays: json['window_days'] ?? 7,
      country: json['country'],
    );
  }
}

// Reusing previous helper classes for Channel and Artist