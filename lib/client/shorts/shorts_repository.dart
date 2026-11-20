import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:global_configuration/global_configuration.dart';
import 'package:http/http.dart' as http;
import 'package:smacredit/client/models/shorts_response.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/repositories/user_repository.dart';

Future<List<Playlist>?> getFeaturedShortPlaylists() async {
  try {
    final url =
        '${GlobalConfiguration().getValue('api_base_url')}/client/featured-short-playlists';
    debugPrint('[getFeaturedShortPlaylists] GET $url');
    final request = http.Request('GET', Uri.parse(url));
    if (currentuser.value.token != null) {
      request.headers['Authorization'] = 'Bearer ${currentuser.value.token}';
    }
    final client = http.Client();
    final streamed = await client.send(request);
    final response = await http.Response.fromStream(streamed);
    client.close();

    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      return data
          .map((p) => Playlist.fromJson(p['playlist'] as Map<String, dynamic>))
          .toList();
    }
    debugPrint('[getFeaturedShortPlaylists] status ${response.statusCode}');
  } catch (e) {
    debugPrint('[getFeaturedShortPlaylists] error: $e');
  }
  return null;
}

Future<VideoResponse?> getShorts({
  int page = 1,
  int limit = 10,
  bool isFollowing = false,
  int? userId,
}) async {
  try {
    final userParam = userId != null ? '&user_id=$userId' : '';
    final url =
        '${GlobalConfiguration().getValue('api_base_url')}/client/shorts'
        '?page=$page&limit=$limit&random=true&is_following=$isFollowing$userParam';

    debugPrint('[getShorts] GET $url');
    final request = http.Request('GET', Uri.parse(url));
    if (currentuser.value.token != null) {
      request.headers['Authorization'] = 'Bearer ${currentuser.value.token}';
    }

    final client = http.Client();
    final streamed = await client.send(request);
    final response = await http.Response.fromStream(streamed);
    client.close();

    if (response.statusCode == 200) {
      return VideoResponse.fromJson(json.decode(response.body));
    }
  } catch (e) {
    // ignore
  }
  return null;
}

Future<List<Playlist>?> getCreatorShortPlaylists(int userId) async {
  try {
    final url =
        '${GlobalConfiguration().getValue('api_base_url')}/client/creator/$userId/short-playlists';
    debugPrint('[getCreatorShortPlaylists] GET $url');
    final request = http.Request('GET', Uri.parse(url));
    if (currentuser.value.token != null) {
      request.headers['Authorization'] = 'Bearer ${currentuser.value.token}';
    }
    final client = http.Client();
    final streamed = await client.send(request);
    final response = await http.Response.fromStream(streamed);
    client.close();

    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      final playlists = data.map((p) => Playlist.fromJson(p)).toList();
      for (final p in playlists) {
        debugPrint(
          '[getCreatorShortPlaylists] id=${p.id} title="${p.title}" '
          'shouldPurchase=${p.shouldPurchase} hasPurchased=${p.hasPurchased}',
        );
      }
      return playlists;
    }
  } catch (e) {
    debugPrint('[getCreatorShortPlaylists] error: $e');
  }
  return null;
}
