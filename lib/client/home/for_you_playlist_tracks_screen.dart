import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smacredit/client/models/for_you_playlists_response.dart'
    as forYouPlaylists;
import 'package:smacredit/client/models/recommended_videos_model.dart'
    as musicVideo;
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/repositories/user_repository.dart';

// Tracks come embedded in the parent for-you-playlists response, so this
// screen just renders the list handed to it — no network pagination needed.
class ForYouPlaylistTracksScreen extends StatefulWidget {
  final forYouPlaylists.ForYouPlaylist playlist;

  const ForYouPlaylistTracksScreen({super.key, required this.playlist});

  @override
  State<ForYouPlaylistTracksScreen> createState() =>
      _ForYouPlaylistTracksScreenState();
}

class _ForYouPlaylistTracksScreenState
    extends State<ForYouPlaylistTracksScreen> {
  bool _opening = false;

  Future<void> _openTrack(musicVideo.Video track) async {
    if (_opening) return;
    setState(() => _opening = true);
    final media = await get_media(track.id);
    if (!mounted) return;
    setState(() => _opening = false);
    if (media != null) {
      Navigator.pushNamed(context, '/Player', arguments: {'video': media.video});
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Track not found or no longer available.'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final tracks = widget.playlist.tracks;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        title: Text(
          widget.playlist.title,
          style: TextStyle(
            color: textColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: BackButton(color: textColor),
      ),
      body: AbsorbPointer(
        absorbing: _opening,
        child: tracks.isEmpty
            ? const Center(
                child: Text('No tracks in this playlist yet.',
                    style: TextStyle(color: Colors.grey)),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: tracks.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) =>
                    _buildTile(tracks[index], isDark, textColor),
              ),
      ),
    );
  }

  Widget _buildTile(musicVideo.Video track, bool isDark, Color textColor) {
    return InkWell(
      onTap: () => _openTrack(track),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: track.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              placeholder: (_, __) => Shimmer.fromColors(
                baseColor: isDark ? Colors.white10 : Colors.grey[300]!,
                highlightColor: isDark ? Colors.white24 : Colors.grey[100]!,
                child: Container(width: 60, height: 60, color: Colors.white),
              ),
              errorWidget: (_, __, ___) => Container(
                width: 60,
                height: 60,
                color: isDark ? Colors.white10 : Colors.grey[300],
                child: const Icon(Icons.music_note, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        track.artist?.fullname ?? 'Featured Artist',
                        style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (track.viewCount > 0) ...[
                      const SizedBox(width: 8),
                      Icon(LucideIcons.headphones,
                          size: 12,
                          color: isDark ? Colors.white38 : Colors.black38),
                      const SizedBox(width: 3),
                      Text(
                        _formatCount(track.viewCount),
                        style: TextStyle(
                          color: isDark ? Colors.white38 : Colors.black38,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Icon(
            LucideIcons.playCircle,
            color: Color(0xFF00D285),
            size: 28,
          ),
        ],
      ),
    );
  }
}
