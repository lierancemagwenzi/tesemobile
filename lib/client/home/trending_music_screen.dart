import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smacredit/client/models/recommended_videos_model.dart'
    as musicVideo;
import 'package:smacredit/client/models/trending_music_response_model.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';

enum TrendingMusicScope { global, country }

class TrendingMusicScreen extends StatefulWidget {
  final TrendingMusicScope scope;

  const TrendingMusicScreen({super.key, required this.scope});

  @override
  State<TrendingMusicScreen> createState() => _TrendingMusicScreenState();
}

class _TrendingMusicScreenState extends State<TrendingMusicScreen> {
  final List<musicVideo.Video> _tracks = [];
  final ScrollController _scrollController = ScrollController();

  bool _loading = false;
  bool _hasMore = true;
  bool _opening = false;
  int _page = 1;
  String? _source;
  static const int _limit = 20;

  bool get _isCountry => widget.scope == TrendingMusicScope.country;
  Color get _accentColor => _isCountry ? const Color(0xFFFF3B30) : const Color(0xFF00D285);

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

    final response = _isCountry
        ? await get_trending_music_country(page: _page, limit: _limit)
        : await get_trending_music_global(page: _page, limit: _limit);

    if (!mounted) return;
    setState(() {
      _loading = false;
      if (response != null && response.data.isNotEmpty) {
        final existing = _tracks.map((v) => v.id).toSet();
        _tracks.addAll(response.data.where((v) => !existing.contains(v.id)));
        _source = response.meta.source;
        _page++;
        // These endpoints return no pagination metadata; a short page means
        // there's nothing left to fetch.
        _hasMore = response.data.length >= _limit;
      } else {
        _hasMore = false;
      }
    });
  }

  Future<void> _onRefresh() async {
    setState(() {
      _tracks.clear();
      _page = 1;
      _hasMore = true;
      _source = null;
    });
    await _load();
  }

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

  String get _title => _isCountry
      ? trendingMusicCountryHeader(_source)
      : trendingMusicGlobalHeader(_source);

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
            Icon(
              _isCountry ? Icons.location_on_rounded : Icons.trending_up_rounded,
              color: _accentColor,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              _title,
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
          child: _tracks.isEmpty && _loading
              ? _buildShimmer()
              : _tracks.isEmpty
                  ? Center(
                      child: Text(
                        _isCountry
                            ? 'No trending music in your area yet.'
                            : 'No trending music yet.',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _tracks.length + (_hasMore ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        if (index >= _tracks.length) {
                          return _buildShimmerTile();
                        }
                        return _buildTile(_tracks[index], isDark, textColor);
                      },
                    ),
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

  Widget _buildShimmer() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (_, __) => _buildShimmerTile(),
    );
  }

  Widget _buildShimmerTile() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[800]!,
      highlightColor: Colors.grey[600]!,
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                    height: 14, width: double.infinity, color: Colors.white),
                const SizedBox(height: 6),
                Container(height: 12, width: 100, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
