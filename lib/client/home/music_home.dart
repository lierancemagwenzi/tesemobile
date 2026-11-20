import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smacredit/client/controller/client_user_controller.dart';
import 'package:smacredit/client/home/all_music_artists.dart';
import 'package:smacredit/client/home/genre_widget.dart';
import 'package:smacredit/client/home/music_search_widget.dart';
import 'package:smacredit/client/home/for_you_playlists_screen.dart';
import 'package:smacredit/client/home/fresh_music_screen.dart';
import 'package:smacredit/client/home/recommended_artists_screen.dart';
import 'package:smacredit/client/home/recommended_music_playlists_screen.dart';
import 'package:smacredit/client/home/discover_music_screen.dart';
import 'package:smacredit/client/home/recommended_music_screen.dart';
import 'package:smacredit/client/home/trending_music_screen.dart';
import 'package:smacredit/client/models/for_you_playlists_response.dart'
    as forYouPlaylists;
import 'package:smacredit/client/models/recommended_videos_model.dart'
    as musicVideo;
import 'package:smacredit/client/models/trending_music_response_model.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/models/UserModel.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/widgets/CustomOverlay.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class MusicHomeWidget extends StatefulWidget {
  const MusicHomeWidget({super.key});

  @override
  StateMVC<MusicHomeWidget> createState() => _MusicHomeWidgetState();
}

class _MusicHomeWidgetState extends StateMVC<MusicHomeWidget> {
  final Color teseRed = const Color(0xFFFF3B30);

  late ClientUserController _con;

  List<musicVideo.Video> _trendingMusicGlobal = [];
  List<musicVideo.Video> _trendingMusicCountry = [];
  List<musicVideo.Video> _recommendedMusic = [];
  List<User> _recommendedArtists = [];
  List<Playlist> _recommendedMusicPlaylists = [];
  List<musicVideo.Video> _freshMusic = [];
  List<forYouPlaylists.ForYouPlaylist> _forYouPlaylists = [];
  List<Playlist> _hotRightNow = [];
  List<musicVideo.Video> _recentlyListened = [];
  String? _trendingMusicGlobalSource;
  String? _trendingMusicCountrySource;
  bool _trendingMusicGlobalHasMore = false;
  bool _trendingMusicCountryHasMore = false;
  bool _recommendedArtistsHasMore = false;
  bool _recommendedMusicPlaylistsHasMore = false;
  bool _freshMusicHasMore = false;
  bool _openingTrendingMusic = false;

  _MusicHomeWidgetState() : super(ClientUserController()) {
    _con = controller as ClientUserController;
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    _con.listenForMusicDashboard();
    _con.listenForTrendingMusic();
    _loadTrendingMusicGlobal();
    _loadTrendingMusicCountry();
    _loadRecommendedMusic();
    _loadRecommendedArtists();
    _loadRecommendedMusicPlaylists();
    _loadFreshMusic();
    _loadForYouPlaylists();
    _loadHotRightNow();
    _loadRecentlyListened();
  }

  Future<void> _loadRecentlyListened() async {
    final response = await get_recently_listened(page: 1, limit: 20);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() => _recentlyListened = response.data);
    }
  }

  Future<void> _loadHotRightNow() async {
    final response = await get_popular_albums(page: 1, limit: 10);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() => _hotRightNow = response.data);
    }
  }

  Future<void> _loadForYouPlaylists() async {
    final response = await get_for_you_playlists();
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() => _forYouPlaylists = response.data);
    }
  }

  Future<void> _loadRecommendedMusic() async {
    final response = await get_recommended_music(page: 1, limit: 20);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() => _recommendedMusic = response.data);
    }
  }

  Future<void> _loadRecommendedArtists() async {
    final response = await get_recommended_artists(page: 1, limit: 10);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _recommendedArtists = response.data;
        _recommendedArtistsHasMore = response.pagination.hasNextPage;
      });
    }
  }

  static const int _recommendedMusicPlaylistsGridLimit = 6;

  Future<void> _loadRecommendedMusicPlaylists() async {
    final response = await get_recommended_music_playlists(
        page: 1, limit: _recommendedMusicPlaylistsGridLimit);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _recommendedMusicPlaylists = response.data;
        _recommendedMusicPlaylistsHasMore = response.pagination.hasNextPage;
      });
    }
  }

  static const int _trendingMusicPreviewLimit = 10;

  Future<void> _loadTrendingMusicGlobal() async {
    final response = await get_trending_music_global(
        page: 1, limit: _trendingMusicPreviewLimit);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _trendingMusicGlobal = response.data;
        _trendingMusicGlobalSource = response.meta.source;
        _trendingMusicGlobalHasMore =
            response.data.length >= _trendingMusicPreviewLimit;
      });
    }
  }

  Future<void> _loadTrendingMusicCountry() async {
    final response = await get_trending_music_country(
        page: 1, limit: _trendingMusicPreviewLimit);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _trendingMusicCountry = response.data;
        _trendingMusicCountrySource = response.meta.source;
        _trendingMusicCountryHasMore =
            response.data.length >= _trendingMusicPreviewLimit;
      });
    }
  }

  Future<void> _loadFreshMusic() async {
    final response =
        await get_fresh_music(page: 1, limit: _trendingMusicPreviewLimit);
    if (!mounted) return;
    if (response != null && response.data.isNotEmpty) {
      setState(() {
        _freshMusic = response.data;
        _freshMusicHasMore = response.pagination.hasNextPage;
      });
    }
  }

  void _openFreshMusicScreen() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => const FreshMusicScreen(),
      ),
    );
  }

  void _openTrendingMusicScope(TrendingMusicScope scope) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => TrendingMusicScreen(scope: scope),
      ),
    );
  }

  Future<void> _openTrendingMusicTrack(musicVideo.Video video) async {
    if (_openingTrendingMusic) return;
    setState(() => _openingTrendingMusic = true);
    final media = await get_media(video.id);
    if (!mounted) return;
    setState(() => _openingTrendingMusic = false);
    if (media != null) {
      Navigator.pushNamed(context, '/Player', arguments: {'video': media.video});
    }
  }

  PopupMenuItem<String> _buildSearchMenuItem(
    BuildContext context, {
    required String value,
    required IconData icon,
    required String title,
    required bool isDark,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: InkWell(
        onTap: () {
          _handleSearchNavigation(value);
        },
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSearchNavigation(String type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => type == 'music'
            ? MusicSearchView()
            : type == 'playlists'
            ? PlaylistSearchView()
            : ArtistSearchView(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color backgroundColor = isDark
        ? Colors.black
        : const Color(0xFFF8F9FA);
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color teseGreen = const Color(0xFF00D285);
    final Color teseRed = const Color(0xFFFF3B30);

    // 1. Safety Check for Null Data
    if (_con.musicDashboardResponse == null || _con.trendingData == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF00D285)),
      );
    }

    final discovery = _con.musicDashboardResponse!.data;
    final trending = _con.trendingData!;

    return CustomOverlay(
      loading: _con.loading,
      child: Scaffold(
        backgroundColor: backgroundColor,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // APP BAR (Spotify Style)
            SliverAppBar(
              backgroundColor: backgroundColor,
              floating: true,
              automaticallyImplyLeading: false,
              elevation: 0,
              title: Text(
                "Explore Music/Podcasts",
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                ),
              ),
              actions: [
                PopupMenuButton<String>(
                  // 1. The Trigger Icon
                  icon: Icon(LucideIcons.search, color: textColor),

                  // 2. Visual Styling
                  offset: const Offset(0, 50), // Moves the menu below the bar
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  color: isDark ? const Color(0xFF282828) : Colors.white,

                  // 3. The Logic when an item is clicked
                  onSelected: (String value) {
                    switch (value) {
                      case 'music':
                        // Navigate to Search with Music filter
                        break;
                      case 'artists':
                        // Navigate to Search with Artist filter
                        break;
                      case 'playlists':
                        // Navigate to Search with Playlist/Album filter
                        break;
                    }
                  },

                  // 4. Building the Menu Items
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<String>>[
                        _buildSearchMenuItem(
                          context,
                          value: 'music',
                          icon: LucideIcons.music,
                          title: 'Search Music/Podcasts',
                          isDark: isDark,
                        ),
                        const PopupMenuDivider(height: 1),
                        _buildSearchMenuItem(
                          context,
                          value: 'artists',
                          icon: LucideIcons.users,
                          title: 'Search Artists/Podcasters',
                          isDark: isDark,
                        ),
                        const PopupMenuDivider(height: 1),
                        _buildSearchMenuItem(
                          context,
                          value: 'playlists',
                          icon: LucideIcons.library,
                          title: 'Search Playlists/Albums',
                          isDark: isDark,
                        ),
                      ],
                ),
              ],
            ),

            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _buildInterleavedHomeFeed(
                  isDark: isDark,
                  textColor: textColor,
                  teseGreen: teseGreen,
                  teseRed: teseRed,
                  discovery: discovery,
                  trending: trending,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- DISCOVER BUTTON ---

  Widget _buildDiscoverMusicButton(Color teseGreen) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DiscoverMusicScreen()),
          ),
          icon: const Icon(LucideIcons.compass, color: Colors.white),
          label: const Text(
            'Discover',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: teseGreen,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  // --- HOME FEED ASSEMBLY ---

  // Builds every section as one opaque "block" widget, then weaves a
  // "recently played" card between each pair of blocks that actually
  // rendered (empty sections don't create a gap to fill) — the YouTube-style
  // feel of meeting a familiar track while scrolling between shelves.
  List<Widget> _buildInterleavedHomeFeed({
    required bool isDark,
    required Color textColor,
    required Color teseGreen,
    required Color teseRed,
    required dynamic discovery,
    required dynamic trending,
  }) {
    final List<Widget> blocks = [];

    // 1. GENRES
    blocks.add(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Pick Your Vibe", textColor),
        _buildGenreList(discovery.genres, isDark),
      ],
    ));

    // 1b. DISCOVER BUTTON
    blocks.add(_buildDiscoverMusicButton(teseGreen));

    // 2. TRENDING TRACKS (Large Featured Cards)
    blocks.add(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("Trending Tracks", textColor),
        _buildTrendingTracks(trending.data.trendingTracks, teseRed, isDark),
      ],
    ));

    // 2b. TRENDING MUSIC GLOBALLY
    if (_trendingMusicGlobal.isNotEmpty) {
      blocks.add(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            trendingMusicGlobalHeader(_trendingMusicGlobalSource),
            textColor,
            subTitlte: _trendingMusicGlobalHasMore ? "See All" : null,
            callback: _trendingMusicGlobalHasMore
                ? () => _openTrendingMusicScope(TrendingMusicScope.global)
                : null,
          ),
          _buildTrendingMusicCards(
              _trendingMusicGlobal, teseGreen, "GLOBAL", isDark),
        ],
      ));
    }

    // 2c. TRENDING MUSIC LOCALLY
    if (_trendingMusicCountry.isNotEmpty) {
      blocks.add(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            trendingMusicCountryHeader(_trendingMusicCountrySource),
            textColor,
            subTitlte: _trendingMusicCountryHasMore ? "See All" : null,
            callback: _trendingMusicCountryHasMore
                ? () => _openTrendingMusicScope(TrendingMusicScope.country)
                : null,
          ),
          _buildTrendingMusicCards(
              _trendingMusicCountry, teseRed, "LOCAL", isDark),
        ],
      ));
    }

    // 2d. RECOMMENDED MUSIC (Playlist Banner)
    if (_recommendedMusic.isNotEmpty) {
      blocks.add(_buildRecommendedMusicBanner(
        isDark,
        textColor,
        teseGreen,
        _recommendedMusic.first,
      ));
    }

    // 2e. SOME PICKS FOR YOU (Auto Playlists Banner)
    if (_forYouPlaylists.isNotEmpty &&
        _forYouPlaylists.first.tracks.isNotEmpty) {
      blocks.add(_buildForYouPlaylistsBanner(isDark, textColor, teseRed));
    }

    // 3. TRENDING ARTISTS (Circular Story-style)
    blocks.add(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          "Artists You'll Love",
          textColor,
          subTitlte: "Explore",
          callback: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (context) => AllArtistsView()),
            );
          },
        ),
        _buildArtistCircleRow(trending.data.trendingArtists, isDark),
      ],
    ));

    // 3c. RECOMMENDED PLAYLISTS/ALBUMS (Grid + Explore More)
    if (_recommendedMusicPlaylists.isNotEmpty) {
      blocks.add(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("Recommended Playlists", textColor),
          _buildRecommendedPlaylistsGrid(_recommendedMusicPlaylists, isDark),
          if (_recommendedMusicPlaylistsHasMore)
            _buildExploreMoreButton(isDark, () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) =>
                      const RecommendedMusicPlaylistsScreen(),
                ),
              );
            }),
        ],
      ));
    }

    // 3d. FRESH MUSIC
    if (_freshMusic.isNotEmpty) {
      blocks.add(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            "Fresh Music",
            textColor,
            subTitlte: _freshMusicHasMore ? "See All" : null,
            callback: _freshMusicHasMore ? _openFreshMusicScreen : null,
          ),
          _buildFreshMusicList(_freshMusic, isDark),
        ],
      ));
    }

    // 3e. RECOMMENDED ARTISTS
    if (_recommendedArtists.isNotEmpty) {
      blocks.add(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            "Recommended Artists",
            textColor,
            subTitlte: _recommendedArtistsHasMore ? "View All" : null,
            callback: _recommendedArtistsHasMore
                ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (context) =>
                            const RecommendedArtistsScreen(),
                      ),
                    );
                  }
                : null,
          ),
          _buildArtistCircleRow(_recommendedArtists, isDark),
        ],
      ));
    }

    // 4. NEW ALBUMS (Latest from Discovery)
    blocks.add(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader("New Albums", textColor),
        _buildAlbumScroll(discovery.albums, isDark),
      ],
    ));

    // 6b. HOT RIGHT NOW (same list styling as Popular Albums)
    if (_hotRightNow.isNotEmpty) {
      blocks.add(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("Hot Right Now", textColor),
          _buildAlbumList(_hotRightNow, isDark),
        ],
      ));
    }

    final List<Widget> feed = [];
    var recentlyListenedIndex = 0;
    for (var i = 0; i < blocks.length; i++) {
      feed.add(blocks[i]);
      // Each track is used at most once — with only one recently-listened
      // song, it shows up in the first gap and then stops instead of
      // repeating in every gap for the rest of the feed.
      if (i < blocks.length - 1 &&
          recentlyListenedIndex < _recentlyListened.length) {
        feed.add(_buildRecentlyListenedInterstitial(
          _recentlyListened[recentlyListenedIndex],
          isDark,
        ));
        recentlyListenedIndex++;
      }
    }
    feed.add(const SizedBox(height: 120)); // Mini Player Clearance

    return feed;
  }

  // --- SUB-WIDGETS ---

  Widget _buildSectionHeader(
    String title,
    Color color, {
    String? subTitlte,
    VoidCallback? callback,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (subTitlte != null && callback != null)
            InkWell(
              onTap: callback,

              child: Text(
                subTitlte,
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Pills for Genres
  Widget _buildGenreList(List genres, bool isDark) {
    return SizedBox(
      height: 45,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: genres.length,
        itemBuilder: (context, i) => InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) =>
                    GenreDetailWidget(genre: genres[i], isDark: isDark),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.black12,
              ),
            ),
            child: Center(
              child: Text(
                genres[i].name ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Featured Trending Tracks
  Widget _buildTrendingTracks(List<Video> tracks, Color teseRed, bool isDark) {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: tracks.length,
        itemBuilder: (context, i) {
          final track = tracks[i];
          return InkWell(
            onTap: () {
              Navigator.pushNamed(
                context,
                '/Player',
                arguments: {'video': track},
              );
            },
            child: Container(
              width: 160,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: 1 == 1
                            ? buildNetworkImage(
                                track.thumbnailUrl ?? '',
                                height: 160,
                                width: 160,
                                isDark: isDark,
                              )
                            : Image.network(
                                track.thumbnailUrl ?? '',
                                height: 160,
                                width: 160,
                                fit: BoxFit.cover,
                              ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: teseRed,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            "TRENDING",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    track.title ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          track.artist?.fullname ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12),
                        ),
                      ),
                      if (track.viewCount != null && track.viewCount! > 0) ...[
                        const SizedBox(width: 4),
                        Icon(LucideIcons.headphones,
                            size: 10, color: Colors.grey.shade500),
                        const SizedBox(width: 2),
                        Text(
                          _formatCount(track.viewCount!),
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 10),
                        ),
                      ],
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

  // Recommended Music — single playlist-style banner using the first track's
  // artwork as the backdrop, opens the full paginated list on tap.
  Widget _buildRecommendedMusicBanner(
      bool isDark, Color textColor, Color accentColor, musicVideo.Video firstTrack) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (context) => const RecommendedMusicScreen(),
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
                  imageUrl: firstTrack.thumbnailUrl ?? '',
                  httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: accentColor.withValues(alpha: 0.2)),
                  errorWidget: (_, __, ___) =>
                      Container(color: accentColor.withValues(alpha: 0.2)),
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
                          color: accentColor,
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
                            const Text(
                              'Recommended For You',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'A playlist picked just for you',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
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
      ),
    );
  }

  // Some Picks For You — single banner using the very first auto-generated
  // playlist's first track as the backdrop, opens the full list of picks.
  Widget _buildForYouPlaylistsBanner(
      bool isDark, Color textColor, Color accentColor) {
    final firstTrack = _forYouPlaylists.first.tracks.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (context) => const ForYouPlaylistsScreen(),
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
                  imageUrl: firstTrack.thumbnailUrl ?? '',
                  httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: accentColor.withValues(alpha: 0.2)),
                  errorWidget: (_, __, ___) =>
                      Container(color: accentColor.withValues(alpha: 0.2)),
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
                          color: accentColor,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          LucideIcons.sparkles,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Some Picks For You',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_forYouPlaylists.length} curated playlists',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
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
      ),
    );
  }

  // Trending Music (Global / Local) Cards
  Widget _buildTrendingMusicCards(
    List<musicVideo.Video> tracks,
    Color badgeColor,
    String badgeText,
    bool isDark,
  ) {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: tracks.length,
        itemBuilder: (context, i) {
          final track = tracks[i];
          return InkWell(
            onTap: () => _openTrendingMusicTrack(track),
            child: Container(
              width: 160,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: buildNetworkImage(
                          track.thumbnailUrl ?? '',
                          height: 160,
                          width: 160,
                          isDark: isDark,
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badgeText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          track.artist?.fullname ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12),
                        ),
                      ),
                      if (track.viewCount > 0) ...[
                        const SizedBox(width: 4),
                        Icon(LucideIcons.headphones,
                            size: 10, color: Colors.grey.shade500),
                        const SizedBox(width: 2),
                        Text(
                          _formatCount(track.viewCount),
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 10),
                        ),
                      ],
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

  // Circular Artists
  Widget _buildArtistCircleRow(List<User> artists, bool isDark) {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: artists.length,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: InkWell(
            onTap: () {
              Navigator.pushNamed(
                context,
                '/CreatorProfile',
                arguments: artists[i],
              );
            },
            child: Column(
              children: [
                CachedNetworkImage(
                  imageUrl: artists[i].selfie ?? '',
                  // 1. Define the dimensions to match your radius (radius 40 = height/width 80)
                  imageBuilder: (context, imageProvider) =>
                      CircleAvatar(radius: 40, backgroundImage: imageProvider),
                  // 2. The Loading State (Spotify-style shimmer or grey circle)
                  placeholder: (context, url) => Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? Colors.white10 : Colors.black87,
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF00D285),
                        ),
                      ),
                    ),
                  ),
                  // 3. The Error State
                  errorWidget: (context, url, error) => Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey[900],
                    ),
                    child: const Icon(LucideIcons.user, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  artists[i].name ?? '',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Vertical Album List (Popular Albums)
  Widget _buildAlbumList(List<Playlist> albums, bool isDark) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: albums.length,
      itemBuilder: (context, i) => ListTile(
        onTap: () {
          Navigator.pushNamed(
            context,
            '/PlaylistVideos',
            arguments: {'playlist': albums[i], 'channel': _con.channel},
          );
        },
        contentPadding: EdgeInsets.zero,
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: 1 == 1
              ? buildNetworkImage(
                  albums[i].thumbnailUrl ?? '',
                  width: 50,
                  height: 50,
                  isDark: isDark,
                )
              : Image.network(
                  albums[i].thumbnailUrl ?? '',
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                ),
        ),
        title: Text(
          albums[i].title ?? '',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Text(
          albums[i].channel?.creator?.fullname ?? '',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        trailing: const Icon(LucideIcons.playCircle, size: 20),
      ),
    );
  }

  // Recommended Playlists/Albums — 2-column layout (max 6, capped by the page
  // size fetched), with an optional "Explore More" button underneath.
  //
  // Built as rows of IntrinsicHeight instead of a GridView with a fixed
  // childAspectRatio: cards without a "Premium" badge are shorter than ones
  // with it, and a fixed aspect ratio left that difference as dead space at
  // the bottom of each cell — visible as an inconsistent gap before whatever
  // section came next. Sizing each row to its own content removes that.
  Widget _buildRecommendedPlaylistsGrid(List<Playlist> playlists, bool isDark) {
    final rows = <Widget>[];
    for (var i = 0; i < playlists.length; i += 2) {
      final second = i + 1 < playlists.length ? playlists[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < playlists.length ? 18 : 0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: _buildRecommendedPlaylistCard(
                        playlists[i], isDark)),
                const SizedBox(width: 14),
                Expanded(
                  child: second != null
                      ? _buildRecommendedPlaylistCard(second, isDark)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: rows),
    );
  }

  Widget _buildRecommendedPlaylistCard(Playlist playlist, bool isDark) {
    final isPremium = playlist.type == 'paid';
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        '/PlaylistVideos',
        arguments: {'playlist': playlist},
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: buildNetworkImage(
                playlist.thumbnailUrl ?? '',
                isDark: isDark,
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
                color: const Color(0xFF00D285).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border:
                    Border.all(color: const Color(0xFF00D285), width: 1),
              ),
              child: const Text(
                'Premium',
                style: TextStyle(
                  color: Color(0xFF00D285),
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

  Widget _buildExploreMoreButton(bool isDark, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Center(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isDark ? Colors.white24 : Colors.black12,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Explore More',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 4. NEW ALBUMS SCROLL (Discovery -> albums)
  Widget _buildAlbumScroll(List<Playlist> albums, bool isDark) {
    return SizedBox(
      height: 210,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: albums.length,
        itemBuilder: (context, i) {
          final album = albums[i];
          return InkWell(
            onTap: () {
              Navigator.pushNamed(
                context,
                '/PlaylistVideos',
                arguments: {'playlist': albums[i], 'channel': _con.channel},
              );
            },
            child: Container(
              width: 140,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: 1 == 1
                        ? buildNetworkImage(
                            album.thumbnailUrl ?? '',
                            height: 140,
                            width: 140,
                            isDark: isDark,
                          )
                        : Image.network(
                            album.thumbnailUrl ?? '',
                            height: 140,
                            width: 140,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) =>
                                Container(color: Colors.grey[900]),
                          ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    album.title ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    album.channel?.creator?.fullname ?? '${AppBrand.appName} Artist',
                    maxLines: 1,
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

  String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '$count';
  }

  // A single full-width banner dropped between two section blocks — the
  // YouTube-feed feel of bumping into something familiar while scrolling
  // through shelves, rather than a whole dedicated section of its own.
  Widget _buildRecentlyListenedInterstitial(
      musicVideo.Video track, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openTrendingMusicTrack(track),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 130,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: track.thumbnailUrl ?? '',
                  httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                      color: const Color(0xFF00D285).withValues(alpha: 0.2)),
                  errorWidget: (_, __, ___) => Container(
                      color: const Color(0xFF00D285).withValues(alpha: 0.2)),
                ),
                Container(color: Colors.black.withValues(alpha: 0.25)),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.75),
                      ],
                      stops: const [0.4, 1.0],
                    ),
                  ),
                ),
                const Center(
                  child: Icon(
                    Icons.play_circle_fill,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        track.artist?.fullname ?? 'Featured Artist',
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Fresh Music — same high-density vertical list styling as "Freshly Added"
  // below, but for musicVideo.Video tracks (needs get_media() before the
  // player can open since it isn't the same Video type /Player expects).
  Widget _buildFreshMusicList(List<musicVideo.Video> tracks, bool isDark) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: tracks.length > 5 ? 5 : tracks.length,
      itemBuilder: (context, i) {
        final track = tracks[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: InkWell(
            onTap: () => _openTrendingMusicTrack(track),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: buildNetworkImage(
                    track.thumbnailUrl ?? '',
                    isDark: isDark,
                    width: 60,
                    height: 60,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            track.artist?.fullname ?? 'Featured Artist',
                            style: TextStyle(
                              color: isDark ? Colors.white54 : Colors.black54,
                              fontSize: 13,
                            ),
                          ),
                          if (track.viewCount > 0) ...[
                            const SizedBox(width: 8),
                            Icon(LucideIcons.headphones,
                                size: 12,
                                color: isDark
                                    ? Colors.white38
                                    : Colors.black38),
                            const SizedBox(width: 3),
                            Text(
                              _formatCount(track.viewCount),
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white38
                                    : Colors.black38,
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
          ),
        );
      },
    );
  }

  // 5. LATEST MUSIC LIST (Discovery -> latest)
  // Styled as a high-density vertical list for quick browsing
  Widget _buildLatestMusicList(List<Video> latest, bool isDark) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: latest.length > 5
          ? 5
          : latest.length, // Limit to top 5 for the dashboard
      itemBuilder: (context, i) {
        final track = latest[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: InkWell(

              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/Player',
                  arguments: {'video': track},
                );
              },
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: 1 == 1
                      ? buildNetworkImage(
                          track.thumbnailUrl ?? '',
                          isDark: isDark,
                          width: 60,
                          height: 60,
                        )
                      : Image.network(
                          track.thumbnailUrl ?? '',
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            track.artist?.fullname ?? 'Featured Artist',
                            style: TextStyle(
                              color: isDark ? Colors.white54 : Colors.black54,
                              fontSize: 13,
                            ),
                          ),
                          if (track.viewCount != null &&
                              track.viewCount! > 0) ...[
                            const SizedBox(width: 8),
                            Icon(LucideIcons.headphones,
                                size: 12,
                                color: isDark
                                    ? Colors.white38
                                    : Colors.black38),
                            const SizedBox(width: 3),
                            Text(
                              _formatCount(track.viewCount!),
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white38
                                    : Colors.black38,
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
          ),
        );
      },
    );
  }
}

Widget buildNetworkImage(
  String url, {
  double? height,
  double? width,
  BorderRadius? borderRadius,
  bool isCircle = false,
  required bool isDark,
}) {
  return CachedNetworkImage(
    imageUrl: url,
    httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},

    imageBuilder: (context, imageProvider) => Container(
      height: height,
      width: width ?? double.infinity,
      decoration: BoxDecoration(
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: borderRadius,
        image: DecorationImage(image: imageProvider, fit: BoxFit.cover),
      ),
    ),
    placeholder: (context, url) => Shimmer.fromColors(
      baseColor: isDark ? Colors.white10 : Colors.grey[300]!,
      highlightColor: isDark ? Colors.white24 : Colors.grey[100]!,
      child: Container(
        height: height,
        width: width ?? double.infinity,
        decoration: BoxDecoration(
          color: isDark ? Colors.black : Colors.white,
          shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: borderRadius,
        ),
      ),
    ),
    errorWidget: (context, url, error) => Container(
      height: height,
      width: width ?? double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : Colors.grey[300],
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: borderRadius,
      ),
      child: Icon(
        Icons.broken_image,
        color: isDark ? Colors.white30 : Colors.grey,
      ),
    ),
  );
}
