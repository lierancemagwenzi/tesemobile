import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class RecommendedMusicPlaylistsScreen extends StatefulWidget {
  const RecommendedMusicPlaylistsScreen({super.key});

  @override
  State<RecommendedMusicPlaylistsScreen> createState() =>
      _RecommendedMusicPlaylistsScreenState();
}

class _RecommendedMusicPlaylistsScreenState
    extends State<RecommendedMusicPlaylistsScreen> {
  final List<Playlist> _playlists = [];
  final ScrollController _scrollController = ScrollController();

  bool _loading = false;
  bool _hasMore = true;
  int _page = 1;
  static const int _limit = 20;

  @override
  void initState() {
    super.initState();
    _load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 300 &&
        !_loading &&
        _hasMore) {
      _load();
    }
  }

  Future<void> _load() async {
    if (_loading || !_hasMore) return;
    setState(() => _loading = true);

    final response =
        await get_recommended_music_playlists(page: _page, limit: _limit);

    if (!mounted) return;
    setState(() {
      _loading = false;
      if (response != null && response.data.isNotEmpty) {
        final existing = _playlists.map((p) => p.id).toSet();
        _playlists
            .addAll(response.data.where((p) => !existing.contains(p.id)));
        _page++;
        _hasMore = response.pagination.hasNextPage;
      } else {
        _hasMore = false;
      }
    });
  }

  Future<void> _onRefresh() async {
    setState(() {
      _playlists.clear();
      _page = 1;
      _hasMore = true;
    });
    await _load();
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
            Icon(LucideIcons.disc3, color: brandGreen, size: 20),
            const SizedBox(width: 8),
            Text(
              'Recommended Playlists',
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
        onRefresh: _onRefresh,
        color: brandGreen,
        child: _playlists.isEmpty && _loading
            ? _buildShimmer()
            : _playlists.isEmpty
                ? const Center(
                    child: Text('No recommended playlists available.',
                        style: TextStyle(color: Colors.grey)),
                  )
                : GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 18,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: _playlists.length + (_hasMore ? 2 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _playlists.length) {
                        return _buildShimmerCard();
                      }
                      return _buildCard(context, _playlists[index], isDark);
                    },
                  ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, Playlist playlist, bool isDark) {
    final isPremium = playlist.type == 'paid';
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        '/PlaylistVideos',
        arguments: {'playlist': playlist},
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(
                imageUrl: playlist.thumbnailUrl ?? '',
                httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                fit: BoxFit.cover,
                placeholder: (_, __) => Shimmer.fromColors(
                  baseColor: Colors.grey[800]!,
                  highlightColor: Colors.grey[600]!,
                  child: Container(color: Colors.white),
                ),
                errorWidget: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.album_rounded,
                      color: Colors.white24, size: 36),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            playlist.title ?? '${AppBrand.appName} Playlist',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            playlist.channel?.creator?.fullname ?? '${AppBrand.appName} Artist',
            style: const TextStyle(color: Colors.grey, fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (isPremium) ...[
            const SizedBox(height: 4),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: brandGreen.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: brandGreen, width: 1),
              ),
              child: Text(
                'Premium',
                style: TextStyle(
                  color: brandGreen,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShimmer() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 18,
        childAspectRatio: 0.72,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => _buildShimmerCard(),
    );
  }

  Widget _buildShimmerCard() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[800]!,
      highlightColor: Colors.grey[600]!,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 12, width: double.infinity, color: Colors.white),
          const SizedBox(height: 4),
          Container(height: 10, width: 80, color: Colors.white),
        ],
      ),
    );
  }
}
