import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:smacredit/client/downloads/downloaddb.dart';
import 'package:smacredit/client/downloads/permissions.dart';
import 'package:smacredit/client/downloads/service.dart';
import 'package:smacredit/client/models/downloadlink.dart';
import 'package:smacredit/client/payments/widgets/channel_purchase_button.dart';
import 'package:smacredit/client/payments/widgets/playlist_purchase_button.dart';
import 'package:smacredit/client/payments/widgets/video_purchase_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/client/controller/client_user_controller.dart';
import 'package:smacredit/client/models/media_response.dart';
import 'package:smacredit/client/payments/widgets/payment_widget.dart';
import 'package:smacredit/client/players/contact_form.dart';
import 'package:smacredit/client/players/custom_dialog.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/client/services/comment_like.dart';
import 'package:smacredit/client/services/comment_service.dart';
import 'package:smacredit/client/shorts/creator_profile.dart';
import 'package:smacredit/client/shorts/shorts_repository.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/content-creator/models/video_stats_model.dart';
import 'package:global_configuration/global_configuration.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/repositories/firestore_env.dart';
import 'package:smacredit/src/repositories/settings_repository.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/utils/xhelper.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:smacredit/src/brand/app_brand.dart';

// ─── Feed model ──────────────────────────────────────────────────────────────

/// Represents an ad entry injected into the feed before its associated video.
class _AdFeedItem {
  final AdModel ad;
  final int videoId;
  _AdFeedItem({required this.ad, required this.videoId});
}

class ShortsScreen extends StatefulWidget {
  final VoidCallback? onExit;
  const ShortsScreen({super.key, this.onExit});

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: ValueListenableBuilder(
        valueListenable: currentuser,
        builder: (context, user, _) {
          return Stack(
            children: [
              // Video feed (full screen)
              IndexedStack(
                index: _tab.index,
                children: [
                  _ShortsTabView(
                      isFollowing: false,
                      isActive: _tab.index == 0),
                  _ShortsTabView(
                      isFollowing: true,
                      isActive: _tab.index == 1),
                ],
              ),

              // Fixed top overlay: back button + tabs
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      if (widget.onExit != null)
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new,
                              color: Colors.white, size: 20),
                          onPressed: widget.onExit,
                        )
                      else
                        const SizedBox(width: 48),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _TabPill(
                                label: 'For You',
                                active: _tab.index == 0,
                                onTap: () => _tab.animateTo(0)),
                            const SizedBox(width: 8),
                            _TabPill(
                                label: 'Following',
                                active: _tab.index == 1,
                                onTap: () => _tab.animateTo(1)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),

            ],
          );
        },
      ),
    );
  }
}

// ─── Tab view ────────────────────────────────────────────────────────────────

class _ShortsTabView extends StatefulWidget {
  final bool isFollowing;
  final bool isActive;
  final int? userId;
  final bool disableCreatorNav;

  const _ShortsTabView({
    required this.isFollowing,
    required this.isActive,
    this.userId,
    this.disableCreatorNav = false,
  });

  @override
  State<_ShortsTabView> createState() => _ShortsTabViewState();
}

class _ShortsTabViewState extends State<_ShortsTabView>
    with AutomaticKeepAliveClientMixin {
  final PageController _pageController = PageController();

  /// Mixed feed: items are either [Video] or [_AdFeedItem].
  final List<Object> _feed = [];

  int _currentIndex = 0;
  bool _isScrolling = false;
  int _page = 1;
  bool _loading = false;
  bool _hasMore = true;

  /// Tracks which video IDs have already been checked for ads so we never
  /// inject duplicates.
  final Set<int> _prefetchedVideoIds = {};

  // Minimum number of videos the user must scroll through between ads, so an
  // ad doesn't get inserted before every single video regardless of how many
  // videos actually carry pending ads server-side.
  static const int _minVideosBetweenAds = 5;
  int _videosSinceLastAd = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(_onScroll);
    _loadMore();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ── Scroll / pagination ────────────────────────────────────────────────────

  void _onScroll() {
    final page = _pageController.page?.round() ?? 0;
    void update() {
      if (!mounted) return;
      if (page != _currentIndex) {
        if (page < _feed.length && _feed[page] is Video) {
          _videosSinceLastAd++;
        }
        setState(() => _currentIndex = page);
      }
      _maybePrefetchAhead(page);
      final videoCount = _feed.whereType<Video>().length;
      if (videoCount - _feedVideoIndexUpTo(page) <= 3 && !_loading && _hasMore) {
        _loadMore();
      }
    }

    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => update());
    } else {
      update();
    }
  }

  /// Returns how many videos in the feed appear at or before feed index [feedIdx].
  int _feedVideoIndexUpTo(int feedIdx) {
    int count = 0;
    for (int i = 0; i <= feedIdx && i < _feed.length; i++) {
      if (_feed[i] is Video) count++;
    }
    return count;
  }

  void _maybePrefetchAhead(int currentPage) {
    // Prefetch for the next 2 items in the feed.
    for (int offset = 1; offset <= 2; offset++) {
      final idx = currentPage + offset;
      if (idx < _feed.length && _feed[idx] is Video) {
        final video = _feed[idx] as Video;
        if (!_prefetchedVideoIds.contains(video.id)) {
          _prefetchMedia(idx);
        }
      }
    }
  }

  /// Fetches media for the [Video] at [feedIndex] and, if ads are present,
  /// inserts [_AdFeedItem] entries immediately before that video in the feed.
  /// Only injects if [feedIndex] is strictly ahead of [_currentIndex] to avoid
  /// needing a jumpToPage call.
  Future<void> _prefetchMedia(int feedIndex) async {
    if (feedIndex <= _currentIndex) return;
    if (feedIndex >= _feed.length) return;
    final item = _feed[feedIndex];
    if (item is! Video) return;

    final videoId = item.id;
    if (_prefetchedVideoIds.contains(videoId)) return;
    _prefetchedVideoIds.add(videoId);

    final MediaResponse? media = await get_media(videoId);
    if (!mounted) return;
    if (media == null || media.ads.isEmpty) return;

    // Only inject unplayed ads.
    final pendingAds = media.ads.where((a) => !a.hasPlayed && a.adUrl.isNotEmpty).toList();
    if (pendingAds.isEmpty) return;

    if (_videosSinceLastAd < _minVideosBetweenAds) return;

    // Re-find the video in the feed — indices may have shifted between the
    // async gap and now.
    final currentIdx = _feed.indexOf(item);
    if (currentIdx == -1) return;
    // Safety: still must be ahead of current page.
    if (currentIdx <= _currentIndex) return;

    setState(() {
      // Insert ad pages immediately before the video, in order.
      for (int i = pendingAds.length - 1; i >= 0; i--) {
        _feed.insert(
          currentIdx,
          _AdFeedItem(ad: pendingAds[i], videoId: videoId),
        );
      }
      _videosSinceLastAd = 0;
    });
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    _loading = true;
    final response = await getShorts(
      page: _page,
      isFollowing: widget.isFollowing,
      userId: widget.userId,
    );
    if (!mounted) return;
    if (response?.data != null && response!.data!.isNotEmpty) {
      setState(() {
        final existing = _feed
            .whereType<Video>()
            .map((v) => v.id)
            .toSet();
        final newVideos =
            response.data!.where((v) => !existing.contains(v.id)).toList();
        _feed.addAll(newVideos);
        _page++;
        _hasMore = response.pagination?.hasNextPage ?? false;
        _loading = false;
      });
      // Trigger prefetch for the first few items on initial load.
      if (_page == 2) {
        for (int i = 0; i < _feed.length && i < 3; i++) {
          if (_feed[i] is Video) {
            _prefetchMedia(i);
          }
        }
      }
    } else {
      setState(() {
        _loading = false;
        _hasMore = false;
      });
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_feed.isEmpty && _loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF00D285)));
    }

    if (_feed.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.video, color: Colors.white38, size: 48),
            const SizedBox(height: 16),
            Text(
              widget.isFollowing
                  ? 'Follow creators to see their shorts here'
                  : 'No shorts available',
              style: const TextStyle(color: Colors.white60, fontSize: 15),
            ),
          ],
        ),
      );
    }

    final totalCount = _feed.length + (_hasMore ? 1 : 0);

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification && !_isScrolling) {
          setState(() => _isScrolling = true);
        } else if (notification is ScrollEndNotification && _isScrolling) {
          final page = _pageController.page?.round() ?? _currentIndex;
          setState(() {
            _isScrolling = false;
            _currentIndex = page;
          });
        }
        return false;
      },
      child: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: totalCount,
        itemBuilder: (ctx, i) {
          if (i >= _feed.length) {
            return const Center(
                child: CircularProgressIndicator(color: Color(0xFF00D285)));
          }
          final item = _feed[i];
          if (item is _AdFeedItem) {
            return _ShortsAdItem(
              key: ValueKey('ad_${item.ad.id}_${item.videoId}'),
              ad: item.ad,
              videoId: item.videoId,
              isActive: widget.isActive && i == _currentIndex && !_isScrolling,
            );
          }
          // item is Video
          final video = item as Video;
          return _ShortVideoItem(
            key: ValueKey(video.id),
            video: video,
            isActive: widget.isActive && i == _currentIndex && !_isScrolling,
            disableCreatorNav: widget.disableCreatorNav,
          );
        },
      ),
    );
  }
}

// ─── Ad feed item (full-screen page) ─────────────────────────────────────────

class _ShortsAdItem extends StatefulWidget {
  final AdModel ad;
  final int videoId;
  final bool isActive;

  const _ShortsAdItem({
    super.key,
    required this.ad,
    required this.videoId,
    required this.isActive,
  });

  @override
  State<_ShortsAdItem> createState() => _ShortsAdItemState();
}

class _ShortsAdItemState extends State<_ShortsAdItem>
    with AutomaticKeepAliveClientMixin {
  VideoPlayerController? _vpc;
  bool _initialized = false;
  bool _disposed = false;
  bool _viewSent = false;
  // A dedicated controller instance for the ad logging calls.
  late final ClientUserController _con;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _con = ClientUserController();
    if (widget.isActive) _initAd();
  }

  @override
  void didUpdateWidget(_ShortsAdItem old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !_initialized) {
      _initAd();
    } else if (widget.isActive && _vpc != null) {
      try { _vpc!.play(); } catch (_) {}
    } else if (!widget.isActive && _vpc != null) {
      try { _vpc!.pause(); } catch (_) {}
    }
  }

  Future<void> _initAd() async {
    if (_initialized || widget.ad.adUrl.isEmpty) return;
    final vpc = VideoPlayerController.networkUrl(Uri.parse(widget.ad.adUrl));
    try {
      await vpc.initialize();
      if (!mounted || _disposed || !widget.isActive) { vpc.dispose(); return; }
      await vpc.play();
      widget.ad.hasPlayed = true;
    } catch (e) {
      debugPrint('_ShortsAdItem init error: $e');
      vpc.dispose();
      return;
    }
    if (mounted && !_disposed) {
      setState(() {
        _vpc = vpc;
        _initialized = true;
      });
      // Log impression.
      _con.logAdImpression({'video_id': widget.videoId, 'ad_id': widget.ad.id});
      // Listen for auto-advance and halfway-view logging.
      vpc.addListener(_onAdProgress);
    } else {
      vpc.dispose();
    }
  }

  void _onAdProgress() {
    if (_disposed || _vpc == null) return;
    final value = _vpc!.value;
    if (!_viewSent && value.duration > Duration.zero) {
      final half = value.duration.inSeconds ~/ 2;
      if (value.position.inSeconds >= half) {
        _viewSent = true;
        _con.logAdView({'video_id': widget.videoId, 'ad_id': widget.ad.id});
      }
    }
  }

  void _showContactForm(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContactAdvertiserForm(
        ad: widget.ad,
        video_id: widget.videoId,
        onSubmit: (formData) async {
          Navigator.pop(ctx);
          final res = await _con.logLead(formData);
          if (!ctx.mounted) return;
          res == true
              ? CustomMessageHandler().showSuccessSnakeBar(
                  ctx, 'Inquiry sent. Advertiser will be in touch.')
              : CustomMessageHandler().showErrorSnakeBar(
                  ctx, 'Something went wrong. Try again.');
        },
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    final v = _vpc;
    _vpc = null;
    try { v?.removeListener(_onAdProgress); } catch (_) {}
    try { v?.pause(); } catch (_) {}
    try { v?.dispose(); } catch (_) {}
    super.dispose();
  }

  Widget _buildAdPlayer() {
    final vpc = _vpc!;
    final size = vpc.value.size;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: VideoPlayer(vpc),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Ad video (or black background while loading).
        _initialized && _vpc != null
            ? _buildAdPlayer()
            : Container(color: Colors.black),

        // Loading indicator.
        if (!_initialized)
          const Center(
            child: SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(
                  color: Color(0xFF00D285), strokeWidth: 3),
            ),
          ),

        // Gradient.
        const _GradientOverlay(),

        // "Ad" badge — top-left.
        Positioned(
          top: 56,
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.white38),
            ),
            child: const Text(
              'Ad',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ),

        // Advertiser info + contact button — bottom-left.
        Positioned(
          bottom: 56,
          left: 16,
          right: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.ad.brand != null)
                Text(
                  widget.ad.brand!,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold),
                ),
              if (widget.ad.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    widget.ad.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => _showContactForm(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D285).withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.mail_outline,
                          color: Colors.black, size: 16),
                      SizedBox(width: 6),
                      Text(
                        'Contact Advertiser',
                        style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Progress bar.
        if (_initialized && _vpc != null)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: _vpc!,
              builder: (_, value, __) {
                final total = value.duration.inMilliseconds;
                final pos = value.position.inMilliseconds;
                final progress =
                    total > 0 ? (pos / total).clamp(0.0, 1.0) : 0.0;
                return LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white24,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Color(0xFF00D285)),
                  minHeight: 2,
                );
              },
            ),
          ),
      ],
    );
  }
}

// ─── Individual short item ───────────────────────────────────────────────────

class _ShortVideoItem extends StatefulWidget {
  final Video video;
  final bool isActive;
  final bool disableCreatorNav;

  const _ShortVideoItem({
    super.key,
    required this.video,
    required this.isActive,
    this.disableCreatorNav = false,
  });

  @override
  StateMVC<_ShortVideoItem> createState() => _ShortVideoItemState();
}

class _ShortVideoItemState extends StateMVC<_ShortVideoItem>
    with AutomaticKeepAliveClientMixin
    implements RouteAware {
  late ClientUserController _con;

  _ShortVideoItemState() : super(ClientUserController()) {
    _con = controller as ClientUserController;
  }

  VideoPlayerController? _vpc;
  MediaResponse? _media;
  bool _initialized = false;
  bool _initInProgress = false;
  bool _accessChecked = false;
  bool _isPlaying = false;
  bool _showPlayIcon = false;
  bool _muted = false;
  bool _disposed = false;
  bool _suppressNextTap = false;
  bool _viewSent = false;
  bool _pausedForNavigation = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _con.listenForVideoStats(widget.video.id);
    final creatorId = widget.video.channel?.userId;
    if (creatorId != null) {
      _con.checkCreatorFollow(creatorId);
      _con.getDefaultLink(creatorId);
    }
    _loadExistingDownloads();
    if (widget.isActive) _initPlayer();
  }

  Future<void> _loadExistingDownloads() async {
    final savedTasks = await DownloadDB.getAllTasks();
    DownloadService.videoToTaskMapping = savedTasks;
    final allTasks = await FlutterDownloader.loadTasks();
    if (allTasks != null) {
      final newMap = Map<String, int>.from(DownloadService.downloadProgress.value);
      for (final task in allTasks) {
        newMap[task.taskId] = task.progress;
      }
      DownloadService.downloadProgress.value = newMap;
    }
  }

  Future<void> _startSecureDownload(BuildContext context, VideoDownloadLink link) async {
    final hasPermission = await TesePermissions.checkStoragePermission();
    if (hasPermission) {
      await DownloadService.requestDownload(
        link.link ?? '',
        widget.video.id,
        widget.video.title ?? '',
        widget.video.getFileName,
        type: 'short',
        artist: widget.video.artist?.fullname,
        album: widget.video.channel?.name,
      );
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permission denied. We need storage access to save videos for offline viewing.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildDownloadButton(BuildContext context) {
    final videoId = widget.video.id;
    return ValueListenableBuilder<Map<String, int>>(
      valueListenable: DownloadService.downloadProgress,
      builder: (context, progressMap, _) {
        final String? taskId = DownloadService.videoToTaskMapping[videoId];
        final int progress = taskId != null ? (progressMap[taskId] ?? 0) : 0;

        if (progress == 100) {
          return FutureBuilder<bool>(
            future: DownloadService.checkIfFileExists(widget.video.getFileName),
            builder: (context, snapshot) {
              if (snapshot.data == true) {
                return _ActionBtn(
                  icon: Icons.check_circle,
                  label: 'Saved',
                  color: const Color(0xFF00D285),
                  onTap: null,
                );
              }
              return _downloadTriggerButton(context);
            },
          );
        }

        if (taskId != null && progress > 0 && progress < 100) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              children: [
                SizedBox(
                  width: 42,
                  height: 42,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress / 100,
                        color: const Color(0xFF00D285),
                        strokeWidth: 3,
                      ),
                      Text(
                        '$progress%',
                        style: const TextStyle(color: Colors.white, fontSize: 9),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                const Text('Saving', style: TextStyle(color: Colors.white, fontSize: 11)),
              ],
            ),
          );
        }

        return _downloadTriggerButton(context);
      },
    );
  }

  Widget _downloadTriggerButton(BuildContext context) {
    return _ActionBtn(
      icon: Icons.download_outlined,
      label: 'Save',
      onTap: () {
        UtilsHelper.ensureAuth(
          context,
          action: 'to download this video',
          onAuthenticated: () async {
            final link = await _con.getDownloadLink(widget.video.id);
            if (link != null && context.mounted) {
              await _startSecureDownload(context, link);
            }
          },
        );
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) routeObserver.subscribe(this, route);
  }

  // ── RouteAware ─────────────────────────────────────────────────────────────
  @override void didPush() {}
  @override void didPop() {}

  @override
  void didPushNext() {
    _pausedForNavigation = true;
    try { _vpc?.pause(); } catch (_) {}
    if (mounted && !_disposed) setState(() => _isPlaying = false);
  }

  @override
  void didPopNext() {
    _pausedForNavigation = false;
    if (widget.isActive && _vpc != null && mounted && !_disposed) {
      try { _vpc!.play(); } catch (_) {}
      setState(() => _isPlaying = true);
    }
  }

  @override
  void didUpdateWidget(_ShortVideoItem old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !_initialized) {
      if (!_pausedForNavigation) _initPlayer();
    } else if (widget.isActive && _vpc != null && !_pausedForNavigation) {
      _isPlaying = true;
      try { _vpc!.play(); } catch (_) {}
    } else if (!widget.isActive && _vpc != null) {
      _pausedForNavigation = false;
      try { _vpc!.pause(); } catch (_) {}
    }
  }

  Future<void> _initPlayer() async {
    if (_initInProgress || _initialized) return;
    _initInProgress = true;
    try {
      await _doInitPlayer();
    } finally {
      _initInProgress = false;
    }
  }

  Future<void> _doInitPlayer() async {
    // Ensure CloudFront cookies are available.
    if (cloudFrontCookieNotifier.value.isEmpty) {
      await cloudFrontCookieNotifier.refreshCookie();
    }
    if (!mounted || _disposed) return;

    final MediaResponse? media = await _con.getMedia(widget.video.id);
    if (!mounted || _disposed) return;

    if (media != null) setState(() => _media = media);

    if (media != null && !media.hasAccess) {
      setState(() => _accessChecked = true);
      return;
    }

    if (media == null &&
        widget.video.accessType?.toLowerCase() == 'paid' &&
        widget.video.hasAccess == false) {
      setState(() => _accessChecked = true);
      return;
    }

    // Access granted — start video playback directly (no ad logic here;
    // ads are injected as separate feed pages in _ShortsTabViewState).
    await _startVideoPlayback(media);
  }

  Future<void> _startVideoPlayback(MediaResponse? media) async {
    String? playbackToken = media?.playbackToken;
    if (playbackToken == null) {
      playbackToken = await _con.getPlaybackToken();
      if (!mounted || _disposed) return;
    }

    final url = media?.video.output ??
        widget.video.output ??
        widget.video.sourceFileUrl;
    if (url == null || url.isEmpty) return;

    final newVpc = VideoPlayerController.networkUrl(
      Uri.parse(url),
      httpHeaders: {
        'Cookie': cloudFrontCookieNotifier.value,
        'x-playback-token': ' $playbackToken',
      },
    );

    try {
      await newVpc.initialize();
      if (!mounted || _disposed) {
        newVpc.dispose();
        return;
      }
      await newVpc.setLooping(true);
      if (!_pausedForNavigation && widget.isActive) await newVpc.play();
    } catch (e) {
      debugPrint('VideoPlayer init error: $e');
      newVpc.dispose();
      return;
    }

    if (mounted && !_disposed) {
      newVpc.addListener(_onVideoProgress);
      setState(() {
        _vpc = newVpc;
        _initialized = true;
        _isPlaying = widget.isActive;
      });
    } else {
      newVpc.dispose();
    }
  }

  void _onVideoProgress() {
    if (_disposed || _vpc == null || _viewSent) return;
    final value = _vpc!.value;
    if (value.duration <= Duration.zero) return;
    final halfSeconds = value.duration.inSeconds ~/ 2;
    final threshold = halfSeconds.clamp(1, 30);
    if (value.position.inSeconds >= threshold) {
      _viewSent = true;
      _sendVideoView();
    }
  }

  Future<void> _sendVideoView() async {
    try {
      final data = await _con.logView(widget.video.id);
      if (data != null && mounted) {
        setState(() => _con.videoStatsModel = data);
      }
    } catch (_) {
      _viewSent = false;
    }
  }

  // ── Paywall / payment ───────────────────────────────────────────────────────

  Future<void> _retryAccess() async {
    setState(() {
      _media = null;
      _accessChecked = false;
      _initialized = false;
      _initInProgress = false;
    });
    _initPlayer();
  }

  Widget _buildPaywall() {
    final reason = _media?.accessReason ?? '';
    final video = _media?.video ?? widget.video;
    final channel = _media?.channel;
    final playlist = _media?.playlist;

    final Widget button;
    if (reason == 'LOCKED_CHANNEL_SUBSCRIPTION_REQUIRED' && channel != null) {
      button = ChannelPurchaseButton(
        channel: channel,
        onPurchaseComplete: _retryAccess,
      );
    } else if (reason == 'LOCKED_PLAYLIST_PURCHASE_REQUIRED' &&
        playlist != null) {
      button = PlaylistPurchaseButton(
        playlist: playlist,
        onPurchaseComplete: _retryAccess,
      );
    } else {
      button = VideoPurchaseButton(
        video: video,
        onPurchaseComplete: _retryAccess,
      );
    }

    return Positioned(
      top: 72,
      right: 16,
      child: SafeArea(
        child: SizedBox(
          width: 180,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: button,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _disposed = true;
    final v = _vpc;
    _vpc = null;
    try { v?.removeListener(_onVideoProgress); } catch (_) {}
    try { v?.pause(); } catch (_) {}
    try { v?.dispose(); } catch (_) {}
    super.dispose();
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    try {
      _muted ? _vpc?.setVolume(0) : _vpc?.setVolume(1);
    } catch (_) {}
  }

  Future<void> _toggleFollow(BuildContext ctx) async {
    final creatorId = widget.video.channel?.userId;
    if (creatorId == null) return;
    UtilsHelper.ensureAuth(
      ctx,
      action: "to follow the creator",
      onAuthenticated: () async {
        if (_con.isFollowingCreator == true) {
          final bool? res =
              await _con.unFollowCreator({"creator_id": creatorId});
          await _con.checkCreatorFollow(creatorId);
          if (!ctx.mounted) return;
          res == true
              ? CustomMessageHandler().showSuccessSnakeBar(ctx, "Unfollowed")
              : CustomMessageHandler()
                  .showErrorSnakeBar(ctx, "Something went wrong");
        } else {
          final bool? res =
              await _con.followCreator({"creator_id": creatorId});
          await _con.checkCreatorFollow(creatorId);
          if (!ctx.mounted) return;
          res == true
              ? CustomMessageHandler().showSuccessSnakeBar(ctx, "Followed")
              : CustomMessageHandler()
                  .showErrorSnakeBar(ctx, "Something went wrong");
        }
      },
    );
  }

  void _openComments(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CommentsBottomSheet(videoId: widget.video.id),
    );
  }

  Future<void> _sendVideoLike() async {
    if (currentuser.value.user == null) return;
    try {
      final VideoStatsModel? data = await _con.logLike(widget.video.id);
      if (data != null && mounted && !_disposed) {
        setState(() => _con.videoStatsModel = data);
      }
    } catch (_) {}
  }

  void _togglePlayPause() {
    if (_suppressNextTap) { _suppressNextTap = false; return; }
    if (!_initialized || _vpc == null) return;
    final nowPlaying = !_isPlaying;
    setState(() {
      _isPlaying = nowPlaying;
      _showPlayIcon = true;
    });
    try {
      nowPlaying ? _vpc!.play() : _vpc!.pause();
    } catch (_) {}
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted && !_disposed) setState(() => _showPlayIcon = false);
    });
  }

  void _navigateToCreatorProfile(
      int userId, Channel? channel, dynamic creator) {
    _suppressNextTap = true;
    _pausedForNavigation = true;
    try { _vpc?.pause(); } catch (_) {}
    if (mounted) setState(() => _isPlaying = false);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShortsProfileScreen(
          userId: userId,
          channelId: channel?.id,
          creatorName: () {
                  final n = creator != null
                      ? '${creator.name ?? ''} ${creator.lastname ?? ''}'.trim()
                      : '';
                  return n.isNotEmpty ? n : channel?.name;
                }(),
          avatarUrl: channel?.logoUrl,
          coverUrl: channel?.coverImageUrl,
        ),
      ),
    );
  }

  Future<void> _shareVideo() async {
    final slug = widget.video.slug;
    if (slug == null || slug.isEmpty) return;
    final apiBase =
        (GlobalConfiguration().getValue('api_base_url') as String?) ?? '';
    final isDev = apiBase.contains('dev');
    final baseUrl = isDev
        ? 'https://client-dev.tese.africa'
        : 'https://tese.africa';
    final url = '$baseUrl/moto/$slug';
    await Share.share(url);
  }

  Future<void> _launchSupportUrl() async {
    final link = _con.defaultLinkModel?.shortLink;
    if (link == null || link.isEmpty) return;

    final channel = _media?.channel ?? widget.video.channel;
    final _creator = channel?.creator ?? widget.video.artist;
    final _cn = _creator != null
        ? '${_creator.name ?? ''} ${_creator.lastname ?? ''}'.trim()
        : '';
    final creatorName = _cn.isNotEmpty ? _cn : (channel?.name ?? 'this creator');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.favorite_rounded, color: Color(0xFF00D285), size: 22),
            SizedBox(width: 10),
            Text('Support Creator'),
          ],
        ),
        content: Text(
          'You\'re about to open an external link to support $creatorName. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00D285),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Support',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final uri = Uri.parse(link);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final video = widget.video;
    final channel = _media?.channel ?? video.channel;
    final creator = channel?.creator ?? _media?.video.artist ?? video.artist;

    return GestureDetector(
      onTap: _togglePlayPause,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Video / thumbnail ──
          _initialized && _vpc != null
              ? _buildPlayer()
              : _buildThumbnail(video.thumbnailUrl),

          // ── Loading indicator (hidden when paywall is shown) ──
          if (!_initialized && widget.isActive && !_accessChecked)
            const Center(
              child: SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  color: Color(0xFF00D285),
                  strokeWidth: 3,
                ),
              ),
            ),

          // ── Gradient overlay ──
          const _GradientOverlay(),

          // ── Right side actions ──
          Positioned(
            right: 12,
            bottom: 120,
            child: _SideActions(
              video: video,
              muted: _muted,
              onMuteTap: _toggleMute,
              liked: _con.videoStatsModel?.liked ?? false,
              likeCount: _con.videoStatsModel?.likes ?? video.likeCount ?? 0,
              viewCount: _con.videoStatsModel?.views ?? video.viewCount ?? 0,
              onLikeTap: _sendVideoLike,
              onCommentTap: () => _openComments(context),
              onShareTap: widget.video.slug != null ? _shareVideo : null,
              onSupportTap:
                  _con.defaultLinkModel != null ? _launchSupportUrl : null,
              supportLink: _con.defaultLinkModel?.shortLink,
              downloadButton: _media?.video.hasAccess == true
                  ? _buildDownloadButton(context)
                  : null,
            ),
          ),

          // ── Creator info + title ──
          Positioned(
            left: 16,
            right: 80,
            bottom: 80,
            child: _CreatorInfo(
              video: video,
              channel: channel,
              creator: creator,
              isFollowing: _con.isFollowingCreator,
              onFollowTap: _toggleFollow,
              onCreatorTap: widget.disableCreatorNav ? () {} : () {
                final userId =
                    widget.video.channel?.userId ?? widget.video.artist?.id;
                if (userId == null) return;
                _navigateToCreatorProfile(userId, channel, creator);
              },
            ),
          ),

          // ── Play / pause flash icon ──
          if (_showPlayIcon)
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isPlaying ? Icons.play_arrow : Icons.pause,
                  color: Colors.white,
                  size: 38,
                ),
              ),
            ),

          // ── Progress bar ──
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildProgressBar(),
          ),

          // ── Paywall overlay ──
          if (_accessChecked) _buildPaywall(),
        ],
      ),
    );
  }


  Widget _buildPlayer() {

    final vpc = _vpc!;

    return ValueListenableBuilder<VideoPlayerValue>(

      valueListenable: vpc,

      builder: (_, value, __) {

        final raw = value.size;

        if (raw.width == 0 || raw.height == 0) {

          return const SizedBox.expand();

        }

// Portrait videos encoded with rotation metadata report their raw

// (pre-rotation) landscape dimensions — swap them so FittedBox

// scales against the actual display size.

        final rotation = value.rotationCorrection;

        final size = (rotation == 90 || rotation == 270)

            ? Size(raw.height, raw.width)

            : raw;

        return SizedBox.expand(

          child: FittedBox(

            fit: BoxFit.cover,

            child: SizedBox(

              width: size.width,

              height: size.height,

              child: VideoPlayer(vpc),

            ),

          ),

        );

      },

    );

  }


  Widget _buildPlayer1() {
    final vpc = _vpc!;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: vpc,
      builder: (_, value, __) {
        final raw = value.size;
        if (raw.width == 0 || raw.height == 0) {
          return const SizedBox.expand();
        }
        final rotation = value.rotationCorrection;
        final size = (rotation == 90 || rotation == 270)
            ? Size(raw.height, raw.width)
            : raw;
        final thumbnailUrl = (_media?.video.thumbnailUrl ?? widget.video.thumbnailUrl) ?? '';
        return Stack(
          fit: StackFit.expand,
          children: [
            // Blurred background — fills dead space instead of black bars
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: CachedNetworkImage(
                imageUrl: thumbnailUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
            Container(color: Colors.black.withOpacity(0.45)),
            // Video at its natural aspect ratio — no cropping
            Center(
              child: AspectRatio(
                aspectRatio: size.width / size.height,
                child: VideoPlayer(vpc),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProgressBar() {
    if (_vpc == null) return const SizedBox.shrink();
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: _vpc!,
      builder: (_, value, __) {
        final total = value.duration.inMilliseconds;
        final pos = value.position.inMilliseconds;
        final progress = total > 0 ? (pos / total).clamp(0.0, 1.0) : 0.0;
        return LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.white24,
          valueColor:
              const AlwaysStoppedAnimation<Color>(Color(0xFF00D285)),
          minHeight: 2,
        );
      },
    );
  }

  Widget _buildThumbnail(String? url) {
    if (url == null || url.isEmpty) {
      return Container(color: Colors.black);
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(color: Colors.black),
      errorWidget: (_, __, ___) => Container(color: Colors.black),
    );
  }
}

// ─── Gradient overlay ────────────────────────────────────────────────────────

class _GradientOverlay extends StatelessWidget {
  const _GradientOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.35),
              Colors.transparent,
              Colors.transparent,
              Colors.black.withOpacity(0.75),
            ],
            stops: const [0.0, 0.15, 0.65, 1.0],
          ),
        ),
      ),
    );
  }
}

// ─── Side actions ────────────────────────────────────────────────────────────

class _SideActions extends StatelessWidget {
  final Video video;
  final bool muted;
  final VoidCallback onMuteTap;
  final bool liked;
  final int likeCount;
  final int viewCount;
  final VoidCallback onLikeTap;
  final VoidCallback onCommentTap;
  final VoidCallback? onShareTap;
  final VoidCallback? onSupportTap;
  final String? supportLink;
  final Widget? downloadButton;

  const _SideActions({
    required this.video,
    required this.muted,
    required this.onMuteTap,
    required this.liked,
    required this.likeCount,
    required this.viewCount,
    required this.onLikeTap,
    required this.onCommentTap,
    this.onShareTap,
    this.onSupportTap,
    this.supportLink,
    this.downloadButton,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ActionBtn(
          icon: liked ? Icons.favorite : Icons.favorite_border,
          label: _fmt(likeCount),
          color: liked ? Colors.red : Colors.white,
          onTap: onLikeTap,
        ),
        _ActionBtn(
          icon: Icons.remove_red_eye_outlined,
          label: _fmt(viewCount),
          onTap: null,
        ),
        _ActionBtn(
          icon: LucideIcons.messageCircle,
          label: 'Comment',
          onTap: onCommentTap,
        ),
        _ActionBtn(icon: LucideIcons.share2, label: 'Share', onTap: onShareTap),
        if (downloadButton != null) downloadButton!,
        if (onSupportTap != null)
          _ActionBtn(
            icon: Icons.favorite_rounded,
            label: 'Support',
            color: const Color(0xFF00D285),
            onTap: onSupportTap,
          ),
        GestureDetector(
          onTap: onMuteTap,
          child: _glassCircle(
            Icon(
              muted ? Icons.volume_off : Icons.volume_up,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  String _fmt(int? n) {
    if (n == null || n == 0) return '0';
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '$n';
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback? onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          children: [
            _glassCircle(Icon(icon, color: color ?? Colors.white, size: 22)),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

Widget _glassCircle(Widget child) {
  return Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.18),
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white24),
    ),
    child: Center(child: child),
  );
}

// ─── Creator info ─────────────────────────────────────────────────────────────

class _CreatorInfo extends StatelessWidget {
  final Video video;
  final Channel? channel;
  final dynamic creator; // User
  final bool? isFollowing;
  final Future<void> Function(BuildContext) onFollowTap;
  final VoidCallback onCreatorTap;

  const _CreatorInfo({
    required this.video,
    required this.channel,
    required this.creator,
    required this.isFollowing,
    required this.onFollowTap,
    required this.onCreatorTap,
  });

  @override
  Widget build(BuildContext context) {
    final creatorFullName = creator != null
        ? '${creator.name ?? ''} ${creator.lastname ?? ''}'.trim()
        : null;
    final name = (creatorFullName?.isNotEmpty == true ? creatorFullName : null)
        ?? channel?.name
        ?? 'Unknown';
    final avatarUrl = channel?.logoUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Avatar + name + follow
        Row(
          children: [
            GestureDetector(
              onTap: onCreatorTap,
              child: _Avatar(url: avatarUrl),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: onCreatorTap,
                child: Text(
                  name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            _FollowButton(
              isFollowing: isFollowing,
              onTap: () => onFollowTap(context),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Title / description
        if (video.title != null && video.title!.isNotEmpty)
          Text(
            video.title!,
            style: const TextStyle(
                color: Colors.white, fontSize: 14, height: 1.4),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

        const SizedBox(height: 10),

        // Sound chip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.music2, color: Colors.white, size: 12),
              const SizedBox(width: 6),
              Text(
                name.isNotEmpty && name != 'Unknown'
                    ? '$name Original'
                    : '${AppBrand.appName} Original Sound',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  final String? url;
  const _Avatar({required this.url});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            colors: [Color(0xFF00D285), Color(0xFFFFD700), Color(0xFFFF4B2B)]),
      ),
      child: url != null && url!.isNotEmpty
          ? ClipOval(
              child:
                  CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover))
          : const Icon(LucideIcons.user, color: Colors.white, size: 20),
    );
  }
}

class _FollowButton extends StatelessWidget {
  final bool? isFollowing;
  final VoidCallback onTap;

  const _FollowButton({required this.isFollowing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final following = isFollowing == true;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: following
              ? null
              : const LinearGradient(colors: [
                  Color(0xFF00D285),
                  Color(0xFFFFD700),
                  Color(0xFFFF4B2B),
                ]),
          color: following ? Colors.white24 : null,
          border: following ? Border.all(color: Colors.white38) : null,
        ),
        child: Text(
          following ? 'Following' : 'Follow',
          style: TextStyle(
            color: following ? Colors.white : Colors.black,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// ─── Tab pill ────────────────────────────────────────────────────────────────

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabPill(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: active ? Colors.transparent : Colors.white38),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black : Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ─── Comments bottom sheet ───────────────────────────────────────────────────

class _CommentsBottomSheet extends StatefulWidget {
  final int videoId;
  const _CommentsBottomSheet({required this.videoId});

  @override
  State<_CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<_CommentsBottomSheet> {
  final TextEditingController _inputController = TextEditingController();
  late Stream<QuerySnapshot> _countStream;
  late Stream<QuerySnapshot> _listStream;
  String? replyingToId;
  String? replyingToName;

  @override
  void initState() {
    super.initState();
    final q = FirebaseFirestore.instance
        .collection(videosCollectionName)
        .doc(widget.videoId.toString())
        .collection('comments');
    _countStream = q.snapshots();
    _listStream = q.snapshots();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  String _formatTimestamp(Timestamp ts) {
    final diff = DateTime.now().difference(ts.toDate());
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Widget _commentLikeButton(String commentId, int userId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection(videosCollectionName)
          .doc(widget.videoId.toString())
          .collection('comments')
          .doc(commentId)
          .snapshots(),
      builder: (_, commentSnap) {
        final data = commentSnap.data?.data() as Map<String, dynamic>?;
        final likesCount = data?['likes_count'] ?? 0;
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection(videosCollectionName)
              .doc(widget.videoId.toString())
              .collection('comments')
              .doc(commentId)
              .collection('likes')
              .doc(userId.toString())
              .snapshots(),
          builder: (_, userLikeSnap) {
            final isLiked = userLikeSnap.data?.exists ?? false;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => CommentLikeService()
                      .toggleCommentLike(widget.videoId, commentId, userId),
                  child: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    size: 16,
                    color: isLiked ? Colors.red : Colors.grey,
                  ),
                ),
                const SizedBox(width: 4),
                if (likesCount > 0)
                  Text('$likesCount',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteComment(String commentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete comment?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await CommentService().deleteComment(widget.videoId, commentId);
    }
  }

  Widget _commentTile(
      String name, String text, String time, String commentId,
      [String? ownerId]) {
    final userId = currentuser.value.user?.id;
    final bool isOwner = ownerId != null &&
        userId != null &&
        ownerId == userId.toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20, top: 12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(radius: 16, backgroundColor: Colors.grey),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$name • $time',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(text, style: const TextStyle(fontSize: 14)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (userId != null)
                          _commentLikeButton(commentId, userId),
                        const SizedBox(width: 15),
                        InkWell(
                          onTap: () => setState(() {
                            replyingToId = commentId;
                            replyingToName = name;
                          }),
                          child: const Text('Reply',
                              style:
                                  TextStyle(fontSize: 12, color: Colors.grey)),
                        ),
                        if (isOwner) ...[
                          const SizedBox(width: 15),
                          InkWell(
                            onTap: () => _confirmDeleteComment(commentId),
                            child: const Text(
                              'Delete',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.redAccent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Nested replies
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection(videosCollectionName)
                  .doc(widget.videoId.toString())
                  .collection('comments')
                  .where('parent_id', isEqualTo: commentId)
                  .snapshots(),
              builder: (_, snap) {
                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return const SizedBox();
                }
                return Column(
                  children: snap.data!.docs.map((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final ts = d['time'] as Timestamp?;
                    return _commentTile(
                      d['user_name'] ?? d['username'] ?? '${AppBrand.appName} User',
                      d['comment'] ?? '',
                      ts != null ? _formatTimestamp(ts) : 'Just now',
                      doc.id,
                      d['user_id']?.toString(),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      expand: false,
      builder: (sheetCtx, scrollController) {
        final isDark =
            Theme.of(sheetCtx).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(sheetCtx).scaffoldBackgroundColor,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header with live count
              StreamBuilder<QuerySnapshot>(
                stream: _countStream,
                builder: (_, snap) {
                  final count = snap.data?.docs.length ?? 0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          count > 0 ? 'Comments ($count)' : 'Comments',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              // Comment input
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const CircleAvatar(
                        radius: 18, backgroundColor: Colors.grey),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _inputController,
                        onFieldSubmitted: (value) {
                          if (value.isEmpty) return;
                          UtilsHelper.ensureAuth(
                            sheetCtx,
                            action: 'to add a comment',
                            onAuthenticated: () {
                              CommentService().postComment(
                                widget.videoId,
                                currentuser.value.user?.id ?? 0,
                                currentuser.value.user?.fullname ??
                                    '${AppBrand.appName} User',
                                value,
                                parentCommentId: replyingToId,
                              );
                              setState(() {
                                replyingToId = null;
                                replyingToName = null;
                              });
                              _inputController.clear();
                            },
                          );
                        },
                        decoration: InputDecoration(
                          hintText: 'Add a comment...',
                          filled: true,
                          labelText: replyingToId != null
                              ? 'Replying to $replyingToName'
                              : null,
                          fillColor: isDark
                              ? const Color(0xFF1C1C1E)
                              : Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Comments list
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _listStream,
                  builder: (_, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator());
                    }
                    if (!snap.hasData || snap.data!.docs.isEmpty) {
                      return const Center(
                        child: Text('No comments yet. Be the first!'),
                      );
                    }
                    return ListView.builder(
                      controller: scrollController,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 15),
                      itemCount: snap.data!.docs.length,
                      itemBuilder: (_, i) {
                        final d = snap.data!.docs[i].data()
                            as Map<String, dynamic>;
                        final ts = d['time'] as Timestamp?;
                        return _commentTile(
                          d['user_name'] ?? d['username'] ?? '${AppBrand.appName} User',
                          d['comment'] ?? '',
                          ts != null ? _formatTimestamp(ts) : 'Just now',
                          snap.data!.docs[i].id,
                          d['user_id']?.toString(),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Login overlay ────────────────────────────────────────────────────────────

class _LoginOverlay extends StatelessWidget {
  const _LoginOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.55),
              Colors.black.withOpacity(0.85),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Icon
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF00D285).withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: const Color(0xFF00D285).withOpacity(0.4),
                      width: 1.5),
                ),
                child: const Icon(Icons.lock_person_outlined,
                    color: Color(0xFF00D285), size: 36),
              ),
              const SizedBox(height: 20),

              // Heading
              const Text(
                'Sign in to watch Shorts',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'Create an account or sign in to enjoy short videos from creators you love.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white60, fontSize: 14, height: 1.5),
                ),
              ),
              const SizedBox(height: 32),

              // Sign in button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00D285),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () =>
                        Navigator.pushNamed(context, '/Login'),
                    child: const Text('Sign In',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Maybe later
              TextButton(
                onPressed: () => Navigator.pushReplacementNamed(
                    context, '/ClientDashboard'),
                child: const Text('Maybe Later',
                    style: TextStyle(color: Colors.white54, fontSize: 14)),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Creator shorts screen ────────────────────────────────────────────────────

class PlaylistShortsScreen extends StatefulWidget {
  final List<Video> videos;
  final int initialIndex;
  final String? playlistTitle;

  const PlaylistShortsScreen({
    super.key,
    required this.videos,
    this.initialIndex = 0,
    this.playlistTitle,
  });

  @override
  State<PlaylistShortsScreen> createState() => _PlaylistShortsScreenState();
}

class _PlaylistShortsScreenState extends State<PlaylistShortsScreen> {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _purchaseDialogShown = false;
  late final int _lastFreePreviewIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _lastFreePreviewIndex = widget.videos.lastIndexWhere(
      (v) => v.isFreePreview == true,
    );
    _pageController = PageController(initialPage: widget.initialIndex);
    _pageController.addListener(() {
      final page = _pageController.page?.round() ?? 0;
      if (page != _currentIndex && mounted) {
        setState(() => _currentIndex = page);
        if (page == _lastFreePreviewIndex && _lastFreePreviewIndex >= 0) {
          _showPurchaseDialog();
        }
      }
    });
  }

  void _showPurchaseDialog() {
    if (_purchaseDialogShown || !mounted) return;
    _purchaseDialogShown = true;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.lock_rounded, color: Color(0xFFFFD700), size: 20),
            SizedBox(width: 10),
            Text('Purchase to Watch More',
                style: TextStyle(color: Colors.white, fontSize: 16)),
          ],
        ),
        content: Text(
          'You\'ve reached the end of the free episodes in the playlist "${widget.playlistTitle ?? 'this playlist'}". Purchase to unlock the rest.',
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not Now',
                style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Purchase',
                style: TextStyle(
                    color: Color(0xFF00D285), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: widget.videos.length,
            itemBuilder: (ctx, i) => _ShortVideoItem(
              key: ValueKey(widget.videos[i].id),
              video: widget.videos[i],
              isActive: i == _currentIndex,
              disableCreatorNav: false,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  if (widget.playlistTitle != null)
                    Expanded(
                      child: Text(
                        widget.playlistTitle!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CreatorShortsScreen extends StatelessWidget {
  final int userId;
  final String? creatorName;

  const CreatorShortsScreen({
    super.key,
    required this.userId,
    this.creatorName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _ShortsTabView(
            isFollowing: false,
            isActive: true,
            userId: userId,
            disableCreatorNav: true,
          ),
          // Back button + title overlay
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  if (creatorName != null && creatorName!.isNotEmpty)
                    Expanded(
                      child: Text(
                        creatorName!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          shadows: [
                            Shadow(blurRadius: 4, color: Colors.black54)
                          ],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
