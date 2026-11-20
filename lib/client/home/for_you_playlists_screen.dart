import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:smacredit/client/home/for_you_playlist_tracks_screen.dart';
import 'package:smacredit/client/models/for_you_playlists_response.dart'
    as forYouPlaylists;
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';

// The for-you-playlists endpoint returns every auto-generated playlist in a
// single response (no pagination), so this screen just fetches once and
// renders each playlist as one block in a SliverList.
class ForYouPlaylistsScreen extends StatefulWidget {
  const ForYouPlaylistsScreen({super.key});

  @override
  State<ForYouPlaylistsScreen> createState() => _ForYouPlaylistsScreenState();
}

class _ForYouPlaylistsScreenState extends State<ForYouPlaylistsScreen> {
  List<forYouPlaylists.ForYouPlaylist> _playlists = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final response = await get_for_you_playlists();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _playlists = response?.data ?? [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.sparkles, color: brandGreen, size: 20),
            const SizedBox(width: 8),
            Text(
              'Some Picks For You',
              style: TextStyle(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        leading: BackButton(color: textColor),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: brandGreen,
        child: _playlists.isEmpty && _loading
            ? _buildShimmer()
            : _playlists.isEmpty
                ? const Center(
                    child: Text('No picks available yet.',
                        style: TextStyle(color: Colors.grey)),
                  )
                : CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.all(16),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildPlaylistBlock(
                                  _playlists[index], isDark, textColor),
                            ),
                            childCount: _playlists.length,
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildPlaylistBlock(
      forYouPlaylists.ForYouPlaylist playlist, bool isDark, Color textColor) {
    final firstTrack = playlist.tracks.isNotEmpty ? playlist.tracks.first : null;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (context) =>
                ForYouPlaylistTracksScreen(playlist: playlist),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 130,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: firstTrack?.thumbnailUrl ?? '',
                httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                fit: BoxFit.cover,
                placeholder: (_, __) =>
                    Container(color: brandGreen.withValues(alpha: 0.2)),
                errorWidget: (_, __, ___) =>
                    Container(color: brandGreen.withValues(alpha: 0.2)),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.85),
                      Colors.black.withValues(alpha: 0.35),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: brandGreen,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        LucideIcons.listMusic,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            playlist.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            playlist.description ??
                                '${playlist.tracks.length} tracks',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      LucideIcons.chevronRight,
                      color: Colors.white70,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Container(
          height: 130,
          decoration: BoxDecoration(
            color: brandGreen.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
