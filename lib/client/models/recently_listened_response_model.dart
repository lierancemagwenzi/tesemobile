import 'package:smacredit/client/models/recommended_videos_model.dart';

class RecentlyListenedResponse {
  final bool success;
  final List<Video> data;

  RecentlyListenedResponse({
    required this.success,
    required this.data,
  });

  factory RecentlyListenedResponse.fromJson(Map<String, dynamic> json) {
    return RecentlyListenedResponse(
      success: json['success'] ?? false,
      data: (json['data'] as List).map((i) => Video.fromJson(i)).toList(),
    );
  }
}
