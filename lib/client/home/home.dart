import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smacredit/client/controller/client_user_controller.dart';
import 'package:smacredit/client/home/tese_drawer.dart';
import 'package:smacredit/client/models/shorts_response.dart';
import 'package:smacredit/client/home/tese_originals_screen.dart';
import 'package:smacredit/client/home/discover_videos_screen.dart';
import 'package:smacredit/client/home/recommended_videos_screen.dart';
import 'package:smacredit/client/home/recommended_playlists_screen.dart';
import 'package:smacredit/client/home/recommended_channels_screen.dart';
import 'package:smacredit/client/home/continue_watching_screen.dart';
import 'package:smacredit/client/home/trending_videos_screen.dart';
import 'package:smacredit/client/home/trending_videos_country_screen.dart';
import 'package:smacredit/client/home/recommended_creators_screen.dart';
import 'package:smacredit/client/models/recommended_videos_model.dart' as recommended;
import 'package:smacredit/client/models/trending_videos_model.dart' as trending;
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/client/shorts/shorts_repository.dart';
import 'package:smacredit/client/shorts/shorts_screen.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/content-creator/models/tese_originals_playlists_response.dart';
import 'package:smacredit/src/models/UserModel.dart';
import 'package:smacredit/src/repositories/settings_repository.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:smacredit/src/utils/xhelper.dart';
import 'package:smacredit/src/widgets/CustomOverlay.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class ClientHomeWidget extends StatefulWidget {
  const ClientHomeWidget({super.key});

  @override
  StateMVC<ClientHomeWidget> createState() => _ClientHomeWidgetState();
}

class _ClientHomeWidgetState extends StateMVC<ClientHomeWidget> {
  late ClientUserController _con;

  _ClientHomeWidgetState() : super(ClientUserController()) {
    _con = controller as ClientUserController;
  }

  List<Video> _shorts = [];
  List<Playlist> _teseOriginals = [];
  List<Playlist> _featuredShortPlaylists = [];
  List<recommended.Video> _recommendedVideos = [];
  bool _openingRecommendedVideo = false;
  List<Playlist> _recommendedPlaylists = [];
  int _recommendedPlaylistsTotal = 0;
  List<Channel> _recommendedChannels = [];
  List<Video> _continueWatching = [];
  int _continueWatchingTotal = 0;
  List<trending.Video> _trendingVideos = [];
  List<trending.Video> _trendingVideosCountry = [];
  List<User> _recommendedCreators = [];

  final PageController _carouselController = PageController();
  int _carouselIndex = 0;
  Timer? _carouselTimer;

  // ─── HOME LAYOUT PERSONALIZATION ──────────────────────────────────────────
  // The featured carousel always stays pinned at the top; every other
  // section below is reordered (and its header text varied) using a seed
  // derived from the signed-in user + the current day, so the layout feels
  // less static without jumping around on every rebuild/scroll.

  static const List<String> _sectionKeys = [
    'continue_watching',
    'trending_global',
    'trending_country',
    'recommended_videos',
    'recommended_playlists',
    'channels_you_may_like',
    'creators_you_may_like',
    'tese_originals',
    'moto_playlists',
    'browse_categories',
    'moto',
    'recent_videos',
    'popular_creators',
    'trending_videos_dashboard',
    'featured_channels',
    'featured_creators',
    // 'featured_videos',
    'dynamic_categories',
  ];

  static const Map<String, List<String>> _headerPool = {
    'continue_watching': [
      'Continue Watching',
      'Pick Up Where You Left Off',
      'Jump Back In',
    ],
    'trending_global': [
      'Trending Globally',
      "What's Trending Now",
      'Hot Around The World',
    ],
    'trending_country': [
      'Trending Near You',
      'Popular In Your Area',
      'Trending Locally',
    ],
    'recommended_videos': [
      'Recommended For You',
      'Picked For You',
      'You Might Like',
    ],
    'recommended_playlists': [
      'Recommended Playlists',
      'Playlists For You',
      'Curated Playlists',
    ],
    'channels_you_may_like': [
      'Channels You May Like',
      'Discover New Channels',
      'Channels To Follow',
    ],
    'creators_you_may_like': [
      'Creators You May Like',
      'Discover New Creators',
      'Creators To Follow',
    ],
    'recent_videos': [
      'Recent Videos',
      'Freshly Added',
      'New Uploads',
    ],
    'popular_creators': [
      'Popular Creators',
      'Fan Favorites',
      'Top Creators',
    ],
    'trending_videos_dashboard': [
      'Trending Videos',
      'Hot Right Now',
      'On The Rise',
    ],
    'featured_channels': [
      'Featured Channels',
      'Spotlight Channels',
    ],
    'featured_creators': [
      'Featured Creators',
      'Creators We Love',
    ],
    'featured_videos': [
      'Featured Videos',
      'Handpicked For You',
    ],
  };

  List<String> _sectionOrder = List.of(_sectionKeys);
  final Map<String, String> _sectionHeaders = {};

  void _personalizeHomeLayout() {
    final userId = currentuser.value.user?.id ?? 0;
    final now = DateTime.now();
    final dateKey = now.year * 10000 + now.month * 100 + now.day;
    final seed = Object.hash(userId, dateKey);

    const pinnedTop = ['tese_originals', 'browse_categories'];

    final order = List<String>.from(_sectionKeys)
      ..removeWhere(pinnedTop.contains);
    order.shuffle(Random(seed));
    _sectionOrder = [...pinnedTop, ...order];

    final headerRandom = Random(seed);
    for (final key in _sectionKeys) {
      final pool = _headerPool[key];
      if (pool != null) {
        _sectionHeaders[key] = pool[headerRandom.nextInt(pool.length)];
      }
    }
  }

  String _headerFor(String key, String fallback) =>
      _sectionHeaders[key] ?? fallback;

  @override
  void initState() {
    super.initState();
    _personalizeHomeLayout();
    _con.listenForDashboard();
    _con.listenForDashboardVideos();
    _con.listenForTrendingCreators();
    _con.listenForDashboardCategories();
    _con.listenForVideoDashboard();
    _loadShorts();
    _loadTeseOriginals();
    _loadFeaturedShortPlaylists();
    _loadRecommendedVideos();
    _loadRecommendedPlaylists();
    _loadRecommendedChannels();
    _loadRecommendedCreators();
    _loadContinueWatching();
    _loadTrendingVideos();
    _loadTrendingVideosCountry();
    _startCarouselTimer();
    pendingVideoSlug.addListener(_onPendingSlug);
    pendingCreatorSlug.addListener(_onPendingCreator);
    pendingChannelId.addListener(_onPendingChannel);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final animation = ModalRoute.of(context)?.animation;
      if (animation == null || animation.isCompleted) {
        _openPendingVideo();
        _openPendingCreator();
        _openPendingChannel();
      } else {
        void listener(AnimationStatus status) {
          if (status == AnimationStatus.completed) {
            animation.removeStatusListener(listener);
            _openPendingVideo();
            _openPendingCreator();
            _openPendingChannel();
          }
        }
        animation.addStatusListener(listener);
      }
    });
  }

  @override
  void dispose() {
    pendingVideoSlug.removeListener(_onPendingSlug);
    pendingCreatorSlug.removeListener(_onPendingCreator);
    pendingChannelId.removeListener(_onPendingChannel);
    _carouselTimer?.cancel();
    _carouselController.dispose();
    super.dispose();
  }

  void _onPendingSlug() {
    if (pendingVideoSlug.value != null) _openPendingVideo();
  }

  void _onPendingCreator() {
    if (pendingCreatorSlug.value != null) _openPendingCreator();
  }

  void _onPendingChannel() {
    if (pendingChannelId.value != null) _openPendingChannel();
  }

  Future<void> _openPendingVideo() async {
    final slug = pendingVideoSlug.value;
    if (slug == null) return;
    pendingVideoSlug.value = null;
    final media = await get_media_by_slug(slug);
    if (!mounted) return;
    if (media != null) {
      Navigator.of(context).pushNamed('/Player', arguments: {'video': media.video});
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Video not found or no longer available.'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _openPendingCreator() async {
    final slug = pendingCreatorSlug.value;
    if (slug == null) return;
    pendingCreatorSlug.value = null;
    final data = await get_creator_by_slug(slug);
    if (!mounted) return;
    if (data != null) {
      Navigator.of(context).pushNamed('/CreatorProfile', arguments: data.creator);
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Creator not found or no longer available.'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  void _openPendingChannel() {
    final id = pendingChannelId.value;
    if (id == null) return;
    pendingChannelId.value = null;
    if (!mounted) return;
    Navigator.of(context).pushNamed('/CreatorChannelView', arguments: Channel(id: id));
  }

  void _startCarouselTimer() {
    _carouselTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final videos = _con.videos.take(10).toList();
      if (videos.length <= 1 || !_carouselController.hasClients) return;
      final next = (_carouselIndex + 1) % videos.length;
      _carouselController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadShorts() async {
    final response = await get_recommended_shorts(page: 1, limit: 100);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() => _shorts = response.data.map(_toShortVideo).toList());
    }
  }

  Video _toShortVideo(recommended.Video v) {
    return Video(
      id: v.id,
      title: v.title,
      description: v.description,
      contentRating: v.contentRating,
      accessType: v.accessType,
      price: v.price,
      currency: v.currency,
      thumbnailUrl: v.thumbnailUrl,
      output: v.output,
      trailer: v.trailer,
      durationSeconds: v.durationSeconds,
      resolutionMax: v.resolutionMax,
      viewCount: v.viewCount,
      createdAt: DateTime.tryParse(v.createdAt),
      artist: v.artist,
      channel: v.channel,
      playlist: v.playlist,
    );
  }

  Future<void> _loadFeaturedShortPlaylists() async {
    final result = await getFeaturedShortPlaylists();
    if (!mounted) return;
    if (result != null && result.isNotEmpty) {
      setState(() => _featuredShortPlaylists = result);
    }
  }

  Future<void> _loadTeseOriginals() async {
    final response = await get_tese_originals(page: 1, limit: 10);
    if (!mounted) return;
    if (response?.playlists.isNotEmpty ?? false) {
      setState(() => _teseOriginals = response!.playlists);
    }
  }

  Future<void> _loadRecommendedVideos() async {
    final response = await get_recommended_videos(page: 1, limit: 6);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() => _recommendedVideos = response.data);
    }
  }

  Future<void> _loadRecommendedPlaylists() async {
    final response = await get_recommended_playlists(page: 1, limit: 5);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _recommendedPlaylists = response.data;
        _recommendedPlaylistsTotal = response.pagination.total;
      });
    }
  }

  Future<void> _loadRecommendedChannels() async {
    final response = await get_recommended_channels(page: 1, limit: 10);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() => _recommendedChannels = response.data);
    }
  }

  Future<void> _loadRecommendedCreators() async {
    final response = await get_recommended_creators(page: 1, limit: 10);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() => _recommendedCreators = response.data);
    }
  }

  Future<void> _loadContinueWatching() async {
    final response = await get_recently_played_videos(page: 1, limit: 5);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _continueWatching = response.data;
        _continueWatchingTotal = response.pagination.total;
      });
    }
  }

  Future<void> _loadTrendingVideos() async {
    final response = await get_trending_videos_global(page: 1, limit: 5);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _trendingVideos = response.data;
      });
    }
  }

  Future<void> _loadTrendingVideosCountry() async {
    final response = await get_trending_videos_country(page: 1, limit: 5);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _trendingVideosCountry = response.data;
      });
    }
  }

  Future<void> _openRecommendedVideo(recommended.Video video) async {
    if (_openingRecommendedVideo) return;
    setState(() => _openingRecommendedVideo = true);
    final media = await get_media(video.id);
    if (!mounted) return;
    setState(() => _openingRecommendedVideo = false);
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
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return CustomOverlay(
      loading: _con.loading,
      child: Scaffold(
        key: _con.scaffoldKey,
        drawer: currentuser.value.user?.userType?.toLowerCase() == 'creator'
            ? TeseDrawer()
            : null,
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading:
              currentuser.value.user?.id != null &&
                  currentuser.value.user?.userType?.toLowerCase() == 'creator'
              ? InkWell(
                  onTap: () => _con.scaffoldKey.currentState?.openDrawer(),
                  child: const Icon(Icons.menu),
                )
              : null,
          centerTitle: true,
          title: Image.asset(
            isDark ? AppBrand.logoLightAsset : AppBrand.logoAsset,
            fit: BoxFit.contain,
            height: 46,
          ),
          actions: [
            IconButton(
              icon: Icon(
                LucideIcons.search,
                color: isDark ? Colors.white : Colors.black,
              ),
              onPressed: () => Navigator.pushNamed(context, '/Search'),
            ),
            IconButton(
              icon: Icon(
                LucideIcons.bell,
                color: isDark ? Colors.white : Colors.black,
              ),
              onPressed: () {
                UtilsHelper.ensureAuth(
                  context,
                  action: "to view account notifications",
                  onAuthenticated: () =>
                      Navigator.pushNamed(context, '/Notifications'),
                );
              },
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_con.videos.isNotEmpty) _buildFeaturedCarousel(),

              _buildDiscoverButton(isDark),

              // if (_con.dashboardModel?.video != null) _buildFeaturedHero(),

              ..._sectionOrder.map((key) => _buildDynamicSection(key, isDark)),

              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }

  // ─── DYNAMIC SECTION DISPATCH ─────────────────────────────────────────────

  Widget _buildDynamicSection(String key, bool isDark) {
    switch (key) {
      case 'continue_watching':
        if (_continueWatching.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Continue Watching'),
              showViewAll: false,
              icon: Icons.history_rounded,
            ),
            const SizedBox(height: 8),
            _buildContinueWatchingStack(isDark),
          ],
        );

      case 'trending_global':
        if (_trendingVideos.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Trending Globally'),
              showViewAll: false,
              icon: Icons.trending_up_rounded,
            ),
            const SizedBox(height: 8),
            _buildTrendingVideosStack(isDark),
          ],
        );

      case 'trending_country':
        if (_trendingVideosCountry.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Trending Near You'),
              showViewAll: false,
              icon: Icons.location_on_rounded,
            ),
            const SizedBox(height: 8),
            _buildTrendingVideosCountryStack(isDark),
          ],
        );

      case 'recommended_videos':
        if (_recommendedVideos.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Recommended For You'),
              showViewAll: false,
              icon: Icons.auto_awesome,
            ),
            const SizedBox(height: 8),
            _buildRecommendedVideosGrid(isDark),
          ],
        );

      case 'recommended_playlists':
        if (_recommendedPlaylists.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Recommended Playlists'),
              showViewAll: false,
              icon: Icons.video_library_rounded,
            ),
            const SizedBox(height: 8),
            _buildRecommendedPlaylistsStack(isDark),
          ],
        );

      case 'channels_you_may_like':
        if (_recommendedChannels.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Channels You May Like'),
              showViewAll: true,
              icon: Icons.person_add_alt_1_rounded,
              onViewAll: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const RecommendedChannelsScreen()),
              ),
            ),
            const SizedBox(height: 8),
            _buildRecommendedChannelsRow(isDark),
          ],
        );

      case 'creators_you_may_like':
        if (_recommendedCreators.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Creators You May Like'),
              showViewAll: true,
              icon: Icons.person_search_rounded,
              onViewAll: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const RecommendedCreatorsScreen()),
              ),
            ),
            const SizedBox(height: 8),
            _buildRecommendedCreatorsRow(isDark),
          ],
        );

      case 'tese_originals':
        if (_teseOriginals.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              '${AppBrand.appName} Originals',
              showViewAll: true,
              icon: Icons.stars_rounded,
              topPadding: 12,
              onViewAll: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TeseOriginalsScreen()),
              ),
            ),
            const SizedBox(height: 8),
            _buildTeseOriginalsRow(isDark),
          ],
        );

      case 'moto_playlists':
        if (_featuredShortPlaylists.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              'Moto Playlists',
              showViewAll: false,
              icon: LucideIcons.flame,
            ),
            const SizedBox(height: 8),
            _buildFeaturedShortPlaylistsRow(isDark),
          ],
        );

      case 'browse_categories':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              "Browse by Category",
              showViewAll: true,
              routeName: '/CategoryExplorer',
            ),
            const SizedBox(height: 8),
            _buildCategoryList(isDark),
          ],
        );

      case 'moto':
        if (_shorts.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              'Moto',
              showViewAll: true,
              icon: LucideIcons.flame,
              onViewAll: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ShortsScreen()),
              ),
            ),
            const SizedBox(height: 8),
            _buildShortsRow(isDark),
          ],
        );

      case 'recent_videos':
        if (!(_con.homeDashboard?.recentVideos.isNotEmpty ?? false)) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Recent Videos'),
              showViewAll: false,
              routeName: '/CreatorExplorer',
            ),
            const SizedBox(height: 8),
            _buildVideoList(isDark, _con.homeDashboard!.recentVideos),
          ],
        );

      case 'popular_creators':
        if (!(_con.homeDashboard?.popularCreators.isNotEmpty ?? false)) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Popular Creators'),
              showViewAll: true,
              routeName: '/CreatorExplorer',
            ),
            const SizedBox(height: 8),
            _buildPopularCreatorList(
              isDark,
              _con.homeDashboard!.popularCreators,
            ),
          ],
        );

      case 'trending_videos_dashboard':
        if (!(_con.homeDashboard?.trendingVideos.isNotEmpty ?? false)) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Trending Videos'),
              showViewAll: false,
              routeName: '/CreatorExplorer',
            ),
            const SizedBox(height: 8),
            _buildVideoList(isDark, _con.homeDashboard!.trendingVideos),
          ],
        );

      case 'featured_channels':
        if (!(_con.homeDashboard?.featuredChannels.isNotEmpty ?? false)) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Featured Channels'),
              showViewAll: false,
              routeName: '/CreatorExplorer',
            ),
            const SizedBox(height: 8),
            _buildFeaturedChannelList(
              isDark,
              _con.homeDashboard!.featuredChannels,
            ),
          ],
        );

      case 'featured_creators':
        if ((_con.dashboardModel?.creators?.length ?? 0) <= 0) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Featured Creators'),
              showViewAll: true,
              routeName: '/CreatorExplorer',
            ),
            const SizedBox(height: 8),
            _buildCreatorList(isDark),
          ],
        );

      case 'featured_videos':
        if (_con.videos.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader(
              context,
              _headerFor(key, 'Featured Videos'),
              showViewAll: false,
              routeName: '/CreatorExplorer',
            ),
            const SizedBox(height: 8),
            _buildVideoList(isDark, _con.videos),
          ],
        );

      case 'dynamic_categories':
        if (_con.the_categories.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _con.the_categories
              .map(
                (e) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(
                      context,
                      e.name ?? '',
                      showViewAll: false,
                      routeName: '/CreatorExplorer',
                    ),
                    const SizedBox(height: 8),
                    _buildVideoList(isDark, e.videos ?? []),
                  ],
                ),
              )
              .toList(),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  // ─── DISCOVER BUTTON ─────────────────────────────────────────────────────

  Widget _buildDiscoverButton(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DiscoverVideosScreen()),
          ),
          icon: const Icon(Icons.explore_outlined, color: Colors.white),
          label: const Text(
            'Discover',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: brandGreen,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  // ─── FEATURED CAROUSEL ───────────────────────────────────────────────────

  Widget _buildFeaturedCarousel() {
    const double heroHeight = 240.0;
    const double radius = 16.0;
    final videos = _con.videos.take(10).toList();

    return Column(
      children: [
        SizedBox(
          height: heroHeight + 16,
          child: PageView.builder(
            controller: _carouselController,
            itemCount: videos.length,
            onPageChanged: (i) => setState(() => _carouselIndex = i),
            itemBuilder: (context, index) {
              final video = videos[index];
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Stack(
                    children: [
                      // Thumbnail
                      CachedNetworkImage(
                        height: heroHeight,
                        width: double.infinity,
                        httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                        imageUrl: video.thumbnailUrl ?? '',
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Shimmer.fromColors(
                          baseColor: Colors.grey[800]!,
                          highlightColor: Colors.grey[600]!,
                          child: Container(height: heroHeight, color: Colors.white),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          height: heroHeight,
                          color: Colors.grey[900],
                          child: const Icon(Icons.broken_image, color: Colors.grey),
                        ),
                      ),
                      // Gradient overlay
                      Container(
                        height: heroHeight,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.85),
                              Colors.black.withValues(alpha: 0.1),
                            ],
                            stops: const [0.0, 0.6],
                          ),
                        ),
                      ),
                      // Content
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: brandGreen,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.stars,
                                      color: Colors.orange, size: 13),
                                  SizedBox(width: 4),
                                  Text(
                                    'FEATURED',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              video.title ?? '${AppBrand.appName} Video',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () => Navigator.pushNamed(
                                context,
                                '/Player',
                                arguments: {'video': video},
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.play_arrow_rounded,
                                  size: 20),
                              label: const Text(
                                'Watch Now',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        // Dot indicators
        if (videos.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(videos.length, (i) {
              final active = i == _carouselIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? brandGreen : Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
      ],
    );
  }

  // ─── FEATURED HERO ────────────────────────────────────────────────────────

  Widget _buildFeaturedHero() {
    const double heroHeight = 240.0;
    const double radius = 16.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            // Thumbnail
            CachedNetworkImage(
              height: heroHeight,
              width: double.infinity,
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              imageUrl: "${_con.dashboardModel?.video?.video?.thumbnailUrl}",
              fit: BoxFit.cover,
              placeholder: (context, url) => Shimmer.fromColors(
                baseColor: Colors.grey[800]!,
                highlightColor: Colors.grey[600]!,
                child: Container(height: heroHeight, color: Colors.white),
              ),
              errorWidget: (context, url, error) => Container(
                height: heroHeight,
                color: Colors.grey[900],
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),

            // Gradient overlay
            Container(
              height: heroHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.black.withValues(alpha: 0.1),
                  ],
                  stops: const [0.0, 0.6],
                ),
              ),
            ),

            // Content
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // FEATURED badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: brandGreen,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.stars, color: Colors.orange, size: 13),
                        SizedBox(width: 4),
                        Text(
                          "FEATURED",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _con.dashboardModel?.video?.video?.title ?? "${AppBrand.appName} Video",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/Player',
                        arguments: {
                          'video': _con.dashboardModel!.video!.video!,
                        },
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text(
                      "Watch Now",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── RECOMMENDED VIDEOS GRID ──────────────────────────────────────────────

  Widget _buildRecommendedVideosGrid(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.78,
            ),
            itemCount: _recommendedVideos.length,
            itemBuilder: (context, index) =>
                _buildRecommendedVideoCard(isDark, _recommendedVideos[index]),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const RecommendedVideosScreen()),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: brandGreen,
                side: BorderSide(color: brandGreen),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.explore_outlined, size: 18),
              label: const Text(
                "Explore More",
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendedVideoCard(bool isDark, recommended.Video video) {
    return InkWell(
      onTap: _openingRecommendedVideo ? null : () => _openRecommendedVideo(video),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CachedNetworkImage(
                    imageUrl: video.thumbnailUrl ?? "",
                    httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Shimmer.fromColors(
                      baseColor: Colors.grey[800]!,
                      highlightColor: Colors.grey[700]!,
                      child: Container(color: Colors.white),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: Colors.grey[900],
                      child: const Icon(Icons.play_circle_outline,
                          color: Colors.white24, size: 32),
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
          const SizedBox(height: 7),
          Text(
            video.title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: isDark ? Colors.white : Colors.black87,
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if ((video.artist?.fullname ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              video.artist!.fullname,
              style: const TextStyle(color: Colors.grey, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (video.isPremium) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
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
                if (video.price != null) ...[
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${video.currency ?? "USD"} ${video.price!.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ─── RECOMMENDED PLAYLISTS STACK ──────────────────────────────────────────

  Widget _buildRecommendedPlaylistsStack(bool isDark) {
    final playlists = _recommendedPlaylists.take(3).toList();
    if (playlists.isEmpty) return const SizedBox.shrink();
    final count = _recommendedPlaylistsTotal > 0
        ? _recommendedPlaylistsTotal
        : _recommendedPlaylists.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const RecommendedPlaylistsScreen()),
        ),
        child: SizedBox(
          height: 190,
          child: Stack(
            children: [
              if (playlists.length > 2)
                Positioned(
                  top: 0,
                  left: 48,
                  right: 24,
                  child: _buildPlaylistStackLayer(playlists[2], opacity: 0.45),
                ),
              if (playlists.length > 1)
                Positioned(
                  top: 12,
                  left: 24,
                  right: 12,
                  child: _buildPlaylistStackLayer(playlists[1], opacity: 0.7),
                ),
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: _buildPlaylistStackFront(playlists[0], count),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylistStackLayer(Playlist playlist, {required double opacity}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: playlist.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: Colors.grey[850]),
              errorWidget: (_, __, ___) => Container(color: Colors.grey[850]),
            ),
            Container(color: Colors.black.withValues(alpha: 1 - opacity)),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistStackFront(Playlist playlist, int count) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: playlist.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              fit: BoxFit.cover,
              placeholder: (_, __) => Shimmer.fromColors(
                baseColor: Colors.grey[800]!,
                highlightColor: Colors.grey[700]!,
                child: Container(color: Colors.white),
              ),
              errorWidget: (_, __, ___) => Container(
                color: Colors.grey[900],
                child: const Icon(Icons.video_library_rounded,
                    color: Colors.white24, size: 40),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.black.withValues(alpha: 0.15),
                  ],
                  stops: const [0.0, 0.75],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: brandGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.video_library_rounded,
                        color: Colors.white, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      '$count PLAYLISTS',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    playlist.title ?? 'Recommended Playlist',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Curated playlists for you',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Explore',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(Icons.chevron_right,
                              color: Colors.white, size: 16),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── CONTINUE WATCHING STACK ──────────────────────────────────────────────

  Widget _buildContinueWatchingStack(bool isDark) {
    final videos = _continueWatching.take(3).toList();
    if (videos.isEmpty) return const SizedBox.shrink();
    final count = _continueWatchingTotal > 0
        ? _continueWatchingTotal
        : _continueWatching.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ContinueWatchingScreen()),
        ),
        child: SizedBox(
          height: 190,
          child: Stack(
            children: [
              if (videos.length > 2)
                Positioned(
                  top: 0,
                  left: 48,
                  right: 24,
                  child: _buildContinueWatchingLayer(videos[2], opacity: 0.45),
                ),
              if (videos.length > 1)
                Positioned(
                  top: 12,
                  left: 24,
                  right: 12,
                  child: _buildContinueWatchingLayer(videos[1], opacity: 0.7),
                ),
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: _buildContinueWatchingFront(videos[0], count),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContinueWatchingLayer(Video video, {required double opacity}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: video.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: Colors.grey[850]),
              errorWidget: (_, __, ___) => Container(color: Colors.grey[850]),
            ),
            Container(color: Colors.black.withValues(alpha: 1 - opacity)),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueWatchingFront(Video video, int count) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: video.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              fit: BoxFit.cover,
              placeholder: (_, __) => Shimmer.fromColors(
                baseColor: Colors.grey[800]!,
                highlightColor: Colors.grey[700]!,
                child: Container(color: Colors.white),
              ),
              errorWidget: (_, __, ___) => Container(
                color: Colors.grey[900],
                child: const Icon(Icons.play_circle_outline,
                    color: Colors.white24, size: 40),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.black.withValues(alpha: 0.15),
                  ],
                  stops: const [0.0, 0.75],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: brandGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history_rounded, color: Colors.white, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'CONTINUE WATCHING',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (video.accessType == 'paid')
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: brandGreen, width: 1),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.workspace_premium,
                          color: Colors.orange, size: 12),
                      SizedBox(width: 4),
                      Text(
                        'PREMIUM',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    video.title ?? '${AppBrand.appName} content',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if ((video.artist?.fullname ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      video.artist!.fullname,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          count > 1
                              ? 'Pick up where you left off · $count videos'
                              : 'Pick up where you left off',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Resume',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(Icons.chevron_right,
                              color: Colors.white, size: 16),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TRENDING VIDEOS STACK ────────────────────────────────────────────────

  Widget _buildTrendingVideosStack(bool isDark) {
    final videos = _trendingVideos.take(3).toList();
    if (videos.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TrendingVideosScreen()),
        ),
        child: SizedBox(
          height: 190,
          child: Stack(
            children: [
              if (videos.length > 2)
                Positioned(
                  top: 0,
                  left: 48,
                  right: 24,
                  child: _buildTrendingVideoLayer(videos[2], opacity: 0.45),
                ),
              if (videos.length > 1)
                Positioned(
                  top: 12,
                  left: 24,
                  right: 12,
                  child: _buildTrendingVideoLayer(videos[1], opacity: 0.7),
                ),
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: _buildTrendingVideoFront(videos[0]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrendingVideoLayer(trending.Video video,
      {required double opacity}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: video.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: Colors.grey[850]),
              errorWidget: (_, __, ___) => Container(color: Colors.grey[850]),
            ),
            Container(color: Colors.black.withValues(alpha: 1 - opacity)),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendingVideoFront(trending.Video video) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: video.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              fit: BoxFit.cover,
              placeholder: (_, __) => Shimmer.fromColors(
                baseColor: Colors.grey[800]!,
                highlightColor: Colors.grey[700]!,
                child: Container(color: Colors.white),
              ),
              errorWidget: (_, __, ___) => Container(
                color: Colors.grey[900],
                child: const Icon(Icons.play_circle_outline,
                    color: Colors.white24, size: 40),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.black.withValues(alpha: 0.15),
                  ],
                  stops: const [0.0, 0.75],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: brandGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.trending_up_rounded,
                        color: Colors.white, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'TRENDING',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    video.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if ((video.artist?.fullname ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      video.artist!.fullname,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Explore Trending Globally',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right, color: Colors.white, size: 16),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TRENDING VIDEOS (COUNTRY) STACK ──────────────────────────────────────

  Widget _buildTrendingVideosCountryStack(bool isDark) {
    final videos = _trendingVideosCountry.take(3).toList();
    if (videos.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const TrendingVideosCountryScreen()),
        ),
        child: SizedBox(
          height: 190,
          child: Stack(
            children: [
              if (videos.length > 2)
                Positioned(
                  top: 0,
                  left: 48,
                  right: 24,
                  child:
                      _buildTrendingVideoCountryLayer(videos[2], opacity: 0.45),
                ),
              if (videos.length > 1)
                Positioned(
                  top: 12,
                  left: 24,
                  right: 12,
                  child:
                      _buildTrendingVideoCountryLayer(videos[1], opacity: 0.7),
                ),
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: _buildTrendingVideoCountryFront(videos[0]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrendingVideoCountryLayer(trending.Video video,
      {required double opacity}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: video.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: Colors.grey[850]),
              errorWidget: (_, __, ___) => Container(color: Colors.grey[850]),
            ),
            Container(color: Colors.black.withValues(alpha: 1 - opacity)),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendingVideoCountryFront(trending.Video video) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: video.thumbnailUrl ?? '',
              httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
              fit: BoxFit.cover,
              placeholder: (_, __) => Shimmer.fromColors(
                baseColor: Colors.grey[800]!,
                highlightColor: Colors.grey[700]!,
                child: Container(color: Colors.white),
              ),
              errorWidget: (_, __, ___) => Container(
                color: Colors.grey[900],
                child: const Icon(Icons.play_circle_outline,
                    color: Colors.white24, size: 40),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.black.withValues(alpha: 0.15),
                  ],
                  stops: const [0.0, 0.75],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: brandGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on_rounded,
                        color: Colors.white, size: 13),
                    SizedBox(width: 4),
                    Text(
                      'TRENDING NEAR YOU',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    video.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if ((video.artist?.fullname ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      video.artist!.fullname,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Explore Trending Locally',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right, color: Colors.white, size: 16),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── RECOMMENDED CHANNELS ROW ─────────────────────────────────────────────

  Widget _buildRecommendedChannelsRow(bool isDark) {
    return SizedBox(
      height: 184,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16, right: 4),
        itemCount: _recommendedChannels.length,
        itemBuilder: (context, index) {
          final ch = _recommendedChannels[index];
          final bool featured = index == 0;
          final double avatarSize = featured ? 88 : 68;
          final double cardWidth = featured ? 152 : 122;

          return InkWell(
            onTap: () => Navigator.pushNamed(
              context,
              '/CreatorChannelView',
              arguments: ch,
            ),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: cardWidth,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.black.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: featured
                      ? brandGreen.withValues(alpha: 0.4)
                      : Colors.transparent,
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CachedNetworkImage(
                      imageUrl: ch.logoUrl ??
                          ch.coverImageUrl ??
                          ch.creator?.selfie ??
                          '',
                      httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                      fit: BoxFit.cover,
                      width: avatarSize,
                      height: avatarSize,
                      placeholder: (_, __) => Shimmer.fromColors(
                        baseColor: Colors.grey[800]!,
                        highlightColor: Colors.grey[700]!,
                        child: Container(
                          width: avatarSize,
                          height: avatarSize,
                          color: Colors.white,
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        width: avatarSize,
                        height: avatarSize,
                        color: Colors.grey[800],
                        child: const Icon(Icons.tv_rounded,
                            color: Colors.white24),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ch.name ?? '${AppBrand.appName} Creator',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: featured ? 14 : 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: brandGreen,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'Visit',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── RECOMMENDED CREATORS ROW ─────────────────────────────────────────────

  Widget _buildRecommendedCreatorsRow(bool isDark) {
    return SizedBox(
      height: 184,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16, right: 4),
        itemCount: _recommendedCreators.length,
        itemBuilder: (context, index) {
          final creator = _recommendedCreators[index];
          final bool featured = index == 0;
          final double avatarSize = featured ? 88 : 68;
          final double cardWidth = featured ? 152 : 122;

          return InkWell(
            onTap: () => Navigator.pushNamed(
              context,
              '/CreatorProfile',
              arguments: creator,
            ),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: cardWidth,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.black.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: featured
                      ? brandGreen.withValues(alpha: 0.4)
                      : Colors.transparent,
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: creator.selfie ?? '',
                      httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                      fit: BoxFit.cover,
                      width: avatarSize,
                      height: avatarSize,
                      placeholder: (_, __) => Shimmer.fromColors(
                        baseColor: Colors.grey[800]!,
                        highlightColor: Colors.grey[700]!,
                        child: Container(
                          width: avatarSize,
                          height: avatarSize,
                          color: Colors.white,
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        width: avatarSize,
                        height: avatarSize,
                        decoration: const BoxDecoration(
                          color: Colors.grey,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person,
                            color: Colors.white24),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    creator.fullname,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: featured ? 14 : 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: brandGreen,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'Visit',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── SHORTS ROW ──────────────────────────────────────────────────────────

  Widget _buildShortsRow(bool isDark) {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        itemCount: _shorts.length,
        itemBuilder: (context, index) {
          final video = _shorts[index];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PlaylistShortsScreen(
                  videos: _shorts,
                  initialIndex: index,
                ),
              ),
            ),
            child: Container(
              width: 115,
              margin: const EdgeInsets.only(right: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Thumbnail
                    video.thumbnailUrl != null && video.thumbnailUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: video.thumbnailUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Shimmer.fromColors(
                              baseColor: Colors.grey[800]!,
                              highlightColor: Colors.grey[700]!,
                              child: Container(color: Colors.white),
                            ),
                            errorWidget: (_, __, ___) =>
                                Container(color: Colors.grey[900]),
                          )
                        : Container(color: Colors.grey[900]),

                    // Gradient
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.7),
                          ],
                          stops: const [0.5, 1.0],
                        ),
                      ),
                    ),

                    // Play icon
                    const Center(
                      child: Icon(Icons.play_circle_outline,
                          color: Colors.white70, size: 32),
                    ),

                    // Title bottom
                    Positioned(
                      bottom: 6,
                      left: 6,
                      right: 6,
                      child: Text(
                        video.title ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── SECTION HEADER ───────────────────────────────────────────────────────

  Widget _buildSectionHeader(
    BuildContext context,
    String title, {
    required bool showViewAll,
    String? routeName,
    VoidCallback? onViewAll,
    IconData? icon,
    double topPadding = 20,
  }) {
    final tap = onViewAll ??
        (routeName != null ? () => Navigator.pushNamed(context, routeName) : null);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: showViewAll ? tap : null,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topPadding, 16, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(icon, size: 20,
                      color: Colors.red),
                ],
              ],
            ),
            if (showViewAll)
              Text(
                "See all",
                style: TextStyle(
                  color: brandGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── CATEGORY LIST ────────────────────────────────────────────────────────

  Widget _buildCategoryList(bool isDark) {
    final categories = _con.dashboardModel?.categories ?? [];
    if (categories.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final Color pillColor = Color(
            int.parse(cat.color?.replaceAll('#', '0xFF') ?? '0xFFFF3B30'),
          );

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => Navigator.pushNamed(context, '/Cat', arguments: cat),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: pillColor.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: pillColor.withValues(alpha: 0.6),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: pillColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      cat.name ?? "",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── CREATOR LIST ─────────────────────────────────────────────────────────

  Widget _buildCreatorList(bool isDark) {
    return SizedBox(
      height: 205,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        itemCount: _con.dashboardModel?.creators?.length ?? 0,
        itemBuilder: (context, index) {
          final creator = _con.dashboardModel!.creators![index].user;
          return InkWell(
            onTap: () => Navigator.pushNamed(
              context,
              '/CreatorProfile',
              arguments: creator!,
            ),
            borderRadius: BorderRadius.circular(75),
            child: Container(
              width: 150,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: creator?.selfie ?? "",
                      httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                      fit: BoxFit.cover,
                      height: 150,
                      width: 150,
                      placeholder: (context, url) => Shimmer.fromColors(
                        baseColor: Colors.grey[800]!,
                        highlightColor: Colors.grey[700]!,
                        child: Container(
                          height: 150,
                          width: 150,
                          color: Colors.white,
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        height: 150,
                        width: 150,
                        color: Colors.grey[800],
                        child: const Icon(
                          Icons.person,
                          color: Colors.white24,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    creator?.fullname ?? "Content Creator",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  const Text(
                    "Creator",
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── VIDEO LIST ───────────────────────────────────────────────────────────

  Widget _buildVideoList(bool isDark, List videos) {
    return SizedBox(
      height: 205,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        itemCount: videos.length,
        itemBuilder: (context, index) {
          final Video video = videos[index];
          return InkWell(
            onTap: () => Navigator.pushNamed(
              context,
              '/Player',
              arguments: {'video': video},
            ),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 160,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thumbnail
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: CachedNetworkImage(
                          imageUrl: video.thumbnailUrl ?? "",
                          fit: BoxFit.cover,
                          httpHeaders: {
                            'Cookie': cloudFrontCookieNotifier.value,
                          },
                          height: 130,
                          width: 160,
                          placeholder: (context, url) => Shimmer.fromColors(
                            baseColor: Colors.grey[800]!,
                            highlightColor: Colors.grey[700]!,
                            child: Container(
                              height: 130,
                              width: 160,
                              color: Colors.white,
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            height: 130,
                            width: 160,
                            color: Colors.grey[800],
                            child: const Icon(
                              Icons.play_circle_outline,
                              color: Colors.white24,
                              size: 36,
                            ),
                          ),
                        ),
                      ),

                      // Price badge (paid content)
                      if (video.accessType == 'paid')
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: brandGreen,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.workspace_premium,
                                  color: Colors.orange,
                                  size: 11,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  "${video.currency ?? "USD"} ${(video.price ?? 0.0).toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 7),

                  // Title
                  Text(
                    video.title ?? "${AppBrand.appName} content",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 3),

                  // Duration + views
                  Row(
                    children: [
                      Text(
                        UtilsHelper.formatLongDuration(
                          video.durationSeconds ?? 0,
                        ),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 11,
                        ),
                      ),
                      const Text(
                        " · ",
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      Flexible(
                        child: Text(
                          "${video.viewCount ?? 0} views",
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── POPULAR CREATOR LIST ─────────────────────────────────────────────────

  Widget _buildPopularCreatorList(bool isDark, List<User> creators) {
    return SizedBox(
      height: 205,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        itemCount: creators.length,
        itemBuilder: (context, index) {
          final creator = creators[index];
          return InkWell(
            onTap: () => Navigator.pushNamed(
              context,
              '/CreatorProfile',
              arguments: creator,
            ),
            borderRadius: BorderRadius.circular(75),
            child: Container(
              width: 150,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: creator.selfie ?? "",
                      httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                      fit: BoxFit.cover,
                      height: 150,
                      width: 150,
                      placeholder: (context, url) => Shimmer.fromColors(
                        baseColor: Colors.grey[800]!,
                        highlightColor: Colors.grey[700]!,
                        child: Container(
                          height: 150,
                          width: 150,
                          color: Colors.white,
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        height: 150,
                        width: 150,
                        color: Colors.grey[800],
                        child: const Icon(
                          Icons.person,
                          color: Colors.white24,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    creator.fullname ?? "Content Creator",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  if ((creator.totalViews ?? 0) > 0)
                    Text(
                      "${creator.totalViews} views",
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── FEATURED CHANNEL LIST ────────────────────────────────────────────────

  Widget _buildFeaturedChannelList(
    bool isDark,
    List<Channel> channels,
  ) {
    return SizedBox(
      height: 190,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        itemCount: channels.length,
        itemBuilder: (context, index) {
          final ch = channels[index];
          return InkWell(
            onTap: () => Navigator.pushNamed(
              context,
              '/CreatorChannelView',
              arguments: ch,
            ),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 160,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CachedNetworkImage(
                      imageUrl: ch.coverImageUrl ?? ch.logoUrl ?? "",
                      httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                      fit: BoxFit.cover,
                      height: 120,
                      width: 160,
                      placeholder: (context, url) => Shimmer.fromColors(
                        baseColor: Colors.grey[800]!,
                        highlightColor: Colors.grey[700]!,
                        child: Container(
                          height: 120,
                          width: 160,
                          color: Colors.white,
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        height: 120,
                        width: 160,
                        color: Colors.grey[800],
                        child: const Icon(
                          Icons.tv,
                          color: Colors.white24,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    ch.name ?? "Channel",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if ((ch.videoCount ?? 0) > 0)
                    Text(
                      "${ch.videoCount} videos",
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── TESE ORIGINALS ROW ──────────────────────────────────────────────────

  Widget _buildTeseOriginalsRow(bool isDark) {
    return SizedBox(
      height: 210,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        itemCount: _teseOriginals.length,
        itemBuilder: (context, index) {
          final playlist = _teseOriginals[index];
          return GestureDetector(
            onTap: () => Navigator.pushNamed(
              context,
              '/PlaylistVideos',
              arguments: {'playlist': playlist},
            ),
            child: Container(
              width: 160,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: CachedNetworkImage(
                          imageUrl: playlist.thumbnailUrl ?? '',
                          fit: BoxFit.cover,
                          height: 130,
                          width: 160,
                          httpHeaders: {
                            'Cookie': cloudFrontCookieNotifier.value,
                          },
                          placeholder: (_, __) => Shimmer.fromColors(
                            baseColor: Colors.grey[800]!,
                            highlightColor: Colors.grey[700]!,
                            child: Container(height: 130, width: 160, color: Colors.white),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            height: 130,
                            width: 160,
                            color: Colors.grey[800],
                            child: const Icon(Icons.video_library_outlined,
                                color: Colors.white24, size: 36),
                          ),
                        ),
                      ),
                      // Tese Original badge
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.stars_rounded,
                                  color: Colors.orange, size: 11),
                              SizedBox(width: 3),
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
                      // Video count badge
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
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    playlist.title ?? '${AppBrand.appName} Original',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── FEATURED SHORT PLAYLISTS ROW ────────────────────────────────────────

  Widget _buildFeaturedShortPlaylistsRow(bool isDark) {
    return SizedBox(
      height: 210,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 16),
        itemCount: _featuredShortPlaylists.length,
        itemBuilder: (context, index) {
          final playlist = _featuredShortPlaylists[index];
          final isPaid = playlist.type == 'paid';
          final videos = playlist.videos ?? [];

          return GestureDetector(
            onTap: videos.isEmpty
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PlaylistShortsScreen(
                          videos: videos,
                          initialIndex: 0,
                          playlistTitle: playlist.title,
                        ),
                      ),
                    ),
            child: Container(
              width: 130,
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: playlist.thumbnailUrl ?? '',
                          fit: BoxFit.cover,
                          height: 160,
                          width: 130,
                          httpHeaders: {
                            'Cookie': cloudFrontCookieNotifier.value,
                          },
                          placeholder: (_, __) => Shimmer.fromColors(
                            baseColor: Colors.grey[800]!,
                            highlightColor: Colors.grey[700]!,
                            child: Container(
                                height: 160, width: 130, color: Colors.white),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            height: 160,
                            width: 130,
                            color: Colors.grey[800],
                            child: const Icon(Icons.video_library_outlined,
                                color: Colors.white24, size: 36),
                          ),
                        ),
                      ),
                      // Gradient
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.65),
                                ],
                                stops: const [0.5, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Paid badge
                      if (isPaid)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF4B2B),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'PAID',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      // Video count badge
                      if ((playlist.videoCount ?? videos.length) > 0)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${playlist.videoCount ?? videos.length} Moto',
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
                  const SizedBox(height: 6),
                  Text(
                    playlist.title ?? '',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: isDark ? Colors.white : Colors.black87,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

}
