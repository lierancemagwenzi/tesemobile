
import '../../src/content-creator/models/channel_model.dart';
import '../../src/models/UserModel.dart';

class ChannelDataResponse {
  final List<Channel> channels;
  final User creator;

  ChannelDataResponse({
    required this.channels,
    required this.creator,
  });

  factory ChannelDataResponse.fromJson(Map<String, dynamic> json) {
    return ChannelDataResponse(
      // Maps the list of dynamic objects to your existing Channel model
      channels: (json['channels'] as List<dynamic>)
          .map((item) => Channel.fromJson(item as Map<String, dynamic>))
          .toList(),

      // Decodes the nested creator object into your existing User model
      creator: User.fromJson(json['creator'] as Map<String, dynamic>),
    );
  }
}