import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/client/controller/client_user_controller.dart';
import 'package:smacredit/client/models/shorts_response.dart';
import 'package:smacredit/client/payments/widgets/playlist_purchase_button.dart';
import 'package:smacredit/client/shorts/shorts_repository.dart';
import 'package:smacredit/client/shorts/shorts_screen.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/utils/xhelper.dart';

class ShortsProfileScreen extends StatefulWidget {
  final int userId;
  final int? channelId;
  final String? creatorName;
  final String? avatarUrl;
  final String? coverUrl;

  const ShortsProfileScreen({
    super.key,
    required this.userId,
    this.channelId,
    this.creatorName,
    this.avatarUrl,
    this.coverUrl,
  });

  @override
  StateMVC<ShortsProfileScreen> createState() => _ShortsProfileScreenState();
}

class _ShortsProfileScreenState extends StateMVC<ShortsProfileScreen>
    with TickerProviderStateMixin {
  late final ClientUserController _con;
  late final TabController _tabController;

  // All Shorts tab
  final List<Video> _shorts = [];
  bool _loading = false;
  bool _hasMore = true;
  int _page = 1;

  // Playlists tab
  List<Playlist> _playlists = [];
  bool _loadingPlaylists = false;
  bool _playlistsLoaded = false;

  _ShortsProfileScreenState() : super(ClientUserController()) {
    _con = controller as ClientUserController;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index == 1 && !_playlistsLoaded) {
        _loadPlaylists();
      }
    });
    if (widget.channelId != null) {
      _con.listenForChannel(widget.channelId!);
    }
    _con.checkCreatorFollow(widget.userId);
    _loadShorts();
    _loadPlaylists();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadShorts() async {
    if (_loading || !_hasMore) return;
    setState(() => _loading = true);
    final response = await getShorts(page: _page, userId: widget.userId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (response?.data != null && response!.data!.isNotEmpty) {
        final existing = _shorts.map((v) => v.id).toSet();
        _shorts.addAll(response.data!.where((v) => !existing.contains(v.id)));
        _page++;
        _hasMore = response.pagination?.hasNextPage ?? false;
      } else {
        _hasMore = false;
      }
    });
  }

  Future<void> _loadPlaylists() async {
    if (_loadingPlaylists) return;
    setState(() => _loadingPlaylists = true);
    final result = await getCreatorShortPlaylists(widget.userId);
    if (!mounted) return;
    setState(() {
      _loadingPlaylists = false;
      _playlistsLoaded = true;
      if (result != null) _playlists = result;
    });
  }

  Future<void> _toggleFollow() async {
    UtilsHelper.ensureAuth(
      context,
      action: 'to follow this creator',
      onAuthenticated: () async {
        if (_con.isFollowingCreator == true) {
          final res = await _con.unFollowCreator({'creator_id': widget.userId});
          await _con.checkCreatorFollow(widget.userId);
          if (!mounted) return;
          res == true
              ? CustomMessageHandler().showSuccessSnakeBar(context, 'Unfollowed')
              : CustomMessageHandler().showErrorSnakeBar(context, 'Something went wrong');
        } else {
          final res = await _con.followCreator({'creator_id': widget.userId});
          await _con.checkCreatorFollow(widget.userId);
          if (!mounted) return;
          res == true
              ? CustomMessageHandler().showSuccessSnakeBar(context, 'Followed')
              : CustomMessageHandler().showErrorSnakeBar(context, 'Something went wrong');
        }
        setState(() {});
      },
    );
  }

  String _fmt(int? n) {
    if (n == null || n == 0) return '0';
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  @override
  Widget build(BuildContext context) {
    final channel = _con.channel;
    final creator = channel?.creator;
    final name = widget.creatorName ?? creator?.fullname ?? channel?.name ?? 'Creator';
    final avatar = channel?.logoUrl ?? widget.avatarUrl;
    final cover = channel?.coverImageUrl ?? widget.coverUrl;
    final following = _con.isFollowingCreator == true;

    return Scaffold(
      backgroundColor: Colors.black,
      body: NestedScrollView(
        headerSliverBuilder: (ctx, _) => [
          // Cover image + back bar
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            backgroundColor: Colors.black,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: cover != null && cover.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: cover,
                      fit: BoxFit.cover,
                      color: Colors.black.withOpacity(0.35),
                      colorBlendMode: BlendMode.darken,
                    )
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF00D285), Color(0xFF00897B)],
                        ),
                      ),
                    ),
            ),
          ),

          // Profile info
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _Avatar(url: avatar, radius: 44),
                      const Spacer(),
                      _FollowBtn(following: following, onTap: _toggleFollow),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                  if (creator?.username != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text('@${creator!.username}',
                          style: TextStyle(
                              color: Colors.grey[400], fontSize: 13)),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _StatItem(
                          value: _fmt(channel?.videoCount), label: 'Videos'),
                      const SizedBox(width: 28),
                      _StatItem(
                          value: _fmt(
                            _shorts.isNotEmpty
                                ? _shorts.first.artist?.followerCount
                                : creator?.followerCount,
                          ),
                          label: 'Followers'),
                      const SizedBox(width: 28),
                      _StatItem(
                          value: _playlistsLoaded
                              ? _fmt(_playlists.length)
                              : '—',
                          label: 'Playlists'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (channel?.description != null &&
                      channel!.description!.isNotEmpty)
                    Text(
                      channel.description!,
                      style: TextStyle(
                          color: Colors.grey[300], fontSize: 13, height: 1.4),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          // Pinned tab bar
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabBarDelegate(
              TabBar(
                controller: _tabController,
                indicatorColor: const Color(0xFF00D285),
                indicatorWeight: 2.5,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.grey,
                labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14),
                tabs: const [
                  Tab(text: 'All Shorts'),
                  Tab(text: 'Playlists'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildShortsGrid(),
            _buildPlaylistsTab(),
          ],
        ),
      ),
    );
  }

  // ── All Shorts tab ────────────────────────────────────────────────────────

  Widget _buildShortsGrid() {
    if (_shorts.isEmpty && _loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF00D285)),
      );
    }
    if (_shorts.isEmpty) {
      return const Center(
        child: Text('No shorts yet',
            style: TextStyle(color: Colors.white54, fontSize: 15)),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200 &&
            !_loading &&
            _hasMore) {
          _loadShorts();
        }
        return false;
      },
      child: GridView.builder(
        padding: const EdgeInsets.all(2),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
          childAspectRatio: 9 / 16,
        ),
        itemCount: _shorts.length + (_hasMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i >= _shorts.length) {
            return const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    color: Color(0xFF00D285), strokeWidth: 2),
              ),
            );
          }
          final video = _shorts[i];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CreatorShortsScreen(
                  userId: widget.userId,
                  creatorName: widget.creatorName,
                ),
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                video.thumbnailUrl != null && video.thumbnailUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: video.thumbnailUrl!,
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            Container(color: Colors.grey[900]),
                        errorWidget: (_, __, ___) =>
                            Container(color: Colors.grey[900]),
                      )
                    : Container(color: Colors.grey[900]),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 36,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black87, Colors.transparent],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 5,
                  left: 5,
                  child: Row(
                    children: [
                      const Icon(Icons.remove_red_eye_outlined,
                          size: 13, color: Colors.white),
                      const SizedBox(width: 3),
                      Text(
                        _fmt(video.viewCount),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            shadows: [
                              Shadow(blurRadius: 4, color: Colors.black),
                            ]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Playlists tab ─────────────────────────────────────────────────────────

  Widget _buildPlaylistsTab() {
    if (_loadingPlaylists && !_playlistsLoaded) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF00D285)),
      );
    }
    if (_playlists.isEmpty && _playlistsLoaded) {
      return const Center(
        child: Text('No playlists yet',
            style: TextStyle(color: Colors.white54, fontSize: 15)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _playlists.length,
      itemBuilder: (ctx, i) => _buildPlaylistCard(_playlists[i]),
    );
  }

  Widget _buildPlaylistCard(Playlist playlist) {
    final shorts = playlist.videos ?? [];
    final isPaid = playlist.type == 'paid';
    final isLocked = isPaid &&
        (playlist.shouldPurchase == true || playlist.hasPurchased != 1);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail
          if (playlist.thumbnailUrl != null)
            GestureDetector(
              onTap: (isLocked || shorts.isEmpty)
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlaylistShortsScreen(
                            videos: shorts,
                            initialIndex: 0,
                            playlistTitle: playlist.title,
                          ),
                        ),
                      ),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                child: Stack(
                  children: [
                    CachedNetworkImage(
                      imageUrl: playlist.thumbnailUrl!,
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(height: 140, color: Colors.grey[900]),
                      errorWidget: (_, __, ___) =>
                          Container(height: 140, color: Colors.grey[900]),
                    ),
                    if (!isLocked && shorts.isNotEmpty)
                      const Positioned.fill(
                        child: Center(
                          child: Icon(Icons.play_circle_fill_rounded,
                              color: Colors.white70, size: 48),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          // Title + badge
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    playlist.title ?? '',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPaid
                        ? const Color(0xFFFF4B2B).withOpacity(0.12)
                        : const Color(0xFF00D285).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isPaid
                          ? const Color(0xFFFF4B2B)
                          : const Color(0xFF00D285),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLocked) ...[
                        Icon(Icons.lock_rounded,
                            color: const Color(0xFFFF4B2B), size: 11),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        isPaid
                            ? (isLocked ? 'Paid' : 'Purchased')
                            : 'Free',
                        style: TextStyle(
                          color: isPaid
                              ? const Color(0xFFFF4B2B)
                              : const Color(0xFF00D285),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Shorts count + price
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Text(
                  '${shorts.length} short${shorts.length == 1 ? '' : 's'}',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
                if (isPaid &&
                    playlist.price != null &&
                    playlist.price! > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    '· ${playlist.currency ?? 'USD'} ${playlist.price!.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFFFF4B2B),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Purchase button (paid playlists only)
          if (isLocked)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: PlaylistPurchaseButton(
                playlist: playlist,
                onPurchaseComplete: _loadPlaylists,
              ),
            ),

          // Shorts mini-strip
          if (shorts.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: shorts.length,
                itemBuilder: (ctx, i) {
                  final video = shorts[i];
                  final gated = isLocked && video.isFreePreview != true;
                  return GestureDetector(
                    onTap: gated
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PlaylistShortsScreen(
                                  videos: shorts,
                                  initialIndex: i,
                                  playlistTitle: playlist.title,
                                ),
                              ),
                            ),
                    child: Container(
                      width: 60,
                      margin: const EdgeInsets.only(right: 6),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: video.thumbnailUrl != null &&
                                    video.thumbnailUrl!.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: video.thumbnailUrl!,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) =>
                                        Container(color: Colors.grey[900]),
                                    errorWidget: (_, __, ___) =>
                                        Container(color: Colors.grey[900]),
                                  )
                                : Container(color: Colors.grey[900]),
                          ),
                          if (gated)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Container(color: Colors.black54),
                            ),
                          if (gated)
                            Positioned(
                              bottom: 4,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF4B2B),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.lock_rounded,
                                          color: Colors.white, size: 8),
                                      SizedBox(width: 2),
                                      Text(
                                        'PAID',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (video.isFreePreview == true)
                            Positioned(
                              bottom: 4,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF00D285),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'FREE',
                                    style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

// ─── SliverPersistentHeaderDelegate for the tab bar ──────────────────────────

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: Colors.black, child: tabBar);
  }

  @override
  bool shouldRebuild(_TabBarDelegate old) => tabBar != old.tabBar;
}

// ─── Small helpers ────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final String? url;
  final double radius;
  const _Avatar({required this.url, this.radius = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            colors: [Color(0xFF00D285), Color(0xFFFFD700), Color(0xFFFF4B2B)]),
      ),
      child: url != null && url!.isNotEmpty
          ? ClipOval(
              child: CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover))
          : const Icon(Icons.person, color: Colors.white),
    );
  }
}

class _FollowBtn extends StatelessWidget {
  final bool following;
  final VoidCallback onTap;
  const _FollowBtn({required this.following, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: following
              ? null
              : const LinearGradient(
                  colors: [Color(0xFF00D285), Color(0xFF00897B)]),
          color: following ? Colors.white12 : null,
          border: following ? Border.all(color: Colors.white24) : null,
        ),
        child: Text(
          following ? 'Following' : 'Follow',
          style: TextStyle(
            color: following ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
      ],
    );
  }
}
