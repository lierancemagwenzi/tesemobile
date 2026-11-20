import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class TeseOriginalsScreen extends StatefulWidget {
  const TeseOriginalsScreen({super.key});

  @override
  State<TeseOriginalsScreen> createState() => _TeseOriginalsScreenState();
}

class _TeseOriginalsScreenState extends State<TeseOriginalsScreen> {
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

    final response = await get_tese_originals(page: _page, limit: _limit);

    if (!mounted) return;
    setState(() {
      _loading = false;
      if (response != null && response.playlists.isNotEmpty) {
        final existing = _playlists.map((p) => p.id).toSet();
        _playlists.addAll(
            response.playlists.where((p) => !existing.contains(p.id)));
        _page++;
        _hasMore = _page <= response.totalPages;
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
            const Icon(Icons.stars_rounded, color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            Text(
              '${AppBrand.appName} Originals',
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
                    child: Text('No originals available.',
                        style: TextStyle(color: Colors.grey)),
                  )
                : GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.78,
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
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        '/PlaylistVideos',
        arguments: {'playlist': playlist},
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CachedNetworkImage(
                    imageUrl: playlist.thumbnailUrl ?? '',
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    placeholder: (_, __) => _buildShimmerCard(),
                    errorWidget: (_, __, ___) => Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[800],
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.video_library_outlined,
                          color: Colors.white24, size: 40),
                    ),
                  ),
                ),
                // Original badge
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.stars_rounded,
                            color: Colors.orange, size: 12),
                        SizedBox(width: 4),
                        Text(
                          'ORIGINAL',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Video count
                if ((playlist.videoCount ?? 0) > 0)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${playlist.videoCount} videos',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            playlist.title ?? '${AppBrand.appName} Original',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (playlist.description != null &&
              playlist.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                playlist.description!,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildShimmer() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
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
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 12, width: 120, color: Colors.white),
          const SizedBox(height: 4),
          Container(height: 10, width: 80, color: Colors.white),
        ],
      ),
    );
  }
}
