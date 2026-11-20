import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smacredit/client/models/recommended_videos_model.dart' as recommended;
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:smacredit/src/utils/xhelper.dart';

class DiscoverVideosScreen extends StatefulWidget {
  const DiscoverVideosScreen({super.key});

  @override
  State<DiscoverVideosScreen> createState() => _DiscoverVideosScreenState();
}

class _DiscoverVideosScreenState extends State<DiscoverVideosScreen> {
  final List<recommended.Video> _videos = [];
  final ScrollController _scrollController = ScrollController();

  bool _loading = false;
  bool _hasMore = true;
  bool _opening = false;
  int _page = 1;
  static const int _limit = 20;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
    _scrollController.addListener(_onScroll);
  }

  // The discover feed is newest-first and unpersonalized server-side, so every
  // open would otherwise show the exact same videos in the exact same order.
  // We peek at the total page count and jump to a random starting page instead.
  Future<void> _initAndLoad() async {
    setState(() => _loading = true);
    final peek = await get_discover_videos(page: 1, limit: _limit);
    if (!mounted) return;

    if (peek == null || peek.data.isEmpty) {
      setState(() {
        _loading = false;
        _hasMore = false;
      });
      return;
    }

    final totalPages = peek.pagination.totalPages;
    final startPage = totalPages > 1 ? Random().nextInt(totalPages) + 1 : 1;

    if (startPage == 1) {
      setState(() {
        _loading = false;
        _videos.addAll(peek.data..shuffle());
        _page = 2;
        _hasMore = peek.pagination.hasNextPage;
      });
    } else {
      _page = startPage;
      setState(() => _loading = false);
      await _load();
    }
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

    final response = await get_discover_videos(page: _page, limit: _limit);

    if (!mounted) return;
    setState(() {
      _loading = false;
      if (response != null && response.data.isNotEmpty) {
        final existing = _videos.map((v) => v.id).toSet();
        final newItems = response.data.where((v) => !existing.contains(v.id)).toList()
          ..shuffle();
        _videos.addAll(newItems);
        _page++;
        _hasMore = response.pagination.hasNextPage;
      } else {
        _hasMore = false;
      }
    });
  }

  Future<void> _onRefresh() async {
    setState(() {
      _videos.clear();
      _page = 1;
      _hasMore = true;
    });
    await _initAndLoad();
  }

  Future<void> _openVideo(recommended.Video video) async {
    if (_opening) return;
    setState(() => _opening = true);
    final media = await get_media(video.id);
    if (!mounted) return;
    setState(() => _opening = false);
    if (media != null) {
      Navigator.pushNamed(context, '/Player', arguments: {'video': media.video});
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Video not found or no longer available.'),
          duration: Duration(seconds: 3),
        ),
      );
    }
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
            const Icon(Icons.explore_outlined, color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            Text(
              'Discover',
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
      body: AbsorbPointer(
        absorbing: _opening,
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: brandGreen,
          child: _videos.isEmpty && _loading
              ? _buildShimmer()
              : _videos.isEmpty
                  ? const Center(
                      child: Text('No videos available.',
                          style: TextStyle(color: Colors.grey)),
                    )
                  : CustomScrollView(
                      controller: _scrollController,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                if (index >= _videos.length) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: _buildShimmerCard(),
                                  );
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildCard(
                                      context, _videos[index], isDark),
                                );
                              },
                              childCount: _videos.length + (_hasMore ? 2 : 0),
                            ),
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, recommended.Video video, bool isDark) {
    return GestureDetector(
      onTap: () => _openVideo(video),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // BANNER
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CachedNetworkImage(
                    imageUrl: video.thumbnailUrl ?? '',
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
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.play_circle_outline,
                          color: Colors.white24, size: 40),
                    ),
                  ),
                ),
                if (video.isPremium)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: brandGreen,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.workspace_premium,
                              color: Colors.orange, size: 11),
                          SizedBox(width: 3),
                          Text(
                            'PREMIUM',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
                      UtilsHelper.formatLongDuration(video.durationSeconds),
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
          const SizedBox(height: 10),
          // TITLE
          Text(
            video.title,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w700,
              fontSize: 14,
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          // ARTIST
          if ((video.artist?.fullname ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              video.artist!.fullname,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 6),
          // PRICING + CURRENCY
          Row(
            children: [
              if (video.isPremium) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: brandGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: brandGreen, width: 1),
                  ),
                  child: Text(
                    'Premium',
                    style: TextStyle(
                      color: brandGreen,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (video.price != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    '${video.currency ?? "USD"} ${video.price!.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ] else
                Text(
                  'Free',
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black54,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShimmer() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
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
            aspectRatio: 16 / 9,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(height: 14, width: double.infinity, color: Colors.white),
          const SizedBox(height: 4),
          Container(height: 12, width: 100, color: Colors.white),
        ],
      ),
    );
  }
}
