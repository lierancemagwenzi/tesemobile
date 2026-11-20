import 'dart:async';
import 'dart:ui';

import 'package:audio_service/audio_service.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/client/controller/client_user_controller.dart';
import 'package:smacredit/client/models/media_response.dart';
import 'package:smacredit/client/payments/widgets/channel_purchase_button.dart';
import 'package:smacredit/client/payments/widgets/playlist_purchase_button.dart';
import 'package:smacredit/client/payments/widgets/video_purchase_button.dart';
import 'package:smacredit/client/players/media_loader.dart';
import 'package:smacredit/client/players/premium_widget.dart';
import 'package:smacredit/client/players/tese_audio_player.dart';
import 'package:smacredit/client/players/video_player_widget.dart';
import 'package:smacredit/main.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class MediaDispatcherScreen extends StatefulWidget {
  final Video video;
  const MediaDispatcherScreen({super.key, required this.video});

  @override
  StateMVC<MediaDispatcherScreen> createState() =>
      _MediaDispatcherScreenState();
}

class _MediaDispatcherScreenState extends StateMVC<MediaDispatcherScreen> {
  MediaResponse? media;
  bool hasFetched = false;
  bool _loading = false;

  // ── Audio preview state ──────────────────────────────────────────────────
  static const int _previewSeconds = 20;
  bool _previewPlaying = false;
  bool _previewEnded = false;
  double _previewProgress = 0.0;
  int _previewElapsed = 0;
  Timer? _previewTimer;
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    getMedia();
  }

  late ClientUserController _con;

  _MediaDispatcherScreenState() : super(ClientUserController()) {
    _con = controller as ClientUserController;
  }

  getMedia() async {
    setState(() => _loading = true);
    MediaResponse? mediaa = await _con.getMedia(widget.video.id);
    setState(() {
      hasFetched = true;
      _loading = false;
      media = mediaa;
    });
    if (mediaa != null) {
      if (mediaa.hasAccess) {
        if (mediaa.video.rating?.triggerWarning == true) {
          bool? proceed = await showAdultContentWarning(
            context: context,
            imageUrl: mediaa.video.rating?.icon ?? "",
            message: mediaa.video.rating?.message ?? "",
          );

          if (proceed != true) {
            Navigator.of(context).pop();
            return;
          } else {
            _navigate();
          }
        } else {
          _navigate();
        }
      } else {
        // Locked audio — start 20-second preview instead of going straight to paywall.
        if (widget.video.isAudio == true &&
            mediaa.video.output != null &&
            mediaa.video.output!.isNotEmpty) {
          _startPreview(mediaa);
        }
      }
    }
  }

  Future<void> _startPreview(MediaResponse m) async {
    try {
      await teseAudioHandler.stop();
      teseAudioHandler.setVideo(m.video, [m.video]);
      await teseAudioHandler.initAudioSession();
      await teseAudioHandler.loadAudio(
        m.video.output ?? '',
        m.video.id,
        m.video.title ?? 'Preview',
        artist: m.video.artist?.fullname ?? '${AppBrand.appName}',
        artUrl: m.video.thumbnailUrl,
      );
    } catch (e) {
      debugPrint('Preview load error: $e');
      return;
    }
    if (!mounted) return;
    setState(() {
      _previewPlaying = true;
      _previewElapsed = 0;
      _previewProgress = 0.0;
    });

    _previewTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      _previewElapsed++;
      setState(() => _previewProgress = _previewElapsed / _previewSeconds);
      if (_previewElapsed >= _previewSeconds) {
        t.cancel();
        teseAudioHandler.stop();
        if (!mounted) return;
        setState(() {
          _previewPlaying = false;
          _previewEnded = true;
        });
      }
    });
  }

  void _lockPreview() {
    _previewTimer?.cancel();
    teseAudioHandler.stop();
    if (!mounted) return;
    setState(() {
      _previewPlaying = false;
      _previewEnded = true;
    });
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    super.dispose();
  }

  _navigate() {
    if (widget.video.isAudio == true) {
      _goToAudioPlayer();
    } else {
      _goToVideoPlayer();
    }
  }

  Widget _buildPurchaseButton() {
    final reason = media?.accessReason ?? '';
    if (reason == 'LOCKED_CHANNEL_SUBSCRIPTION_REQUIRED') {
      return ChannelPurchaseButton(
        channel: media!.channel,
        onPurchaseComplete: () => getMedia(),
      );
    } else if (reason == 'LOCKED_PLAYLIST_PURCHASE_REQUIRED') {
      return PlaylistPurchaseButton(
        playlist: media!.playlist,
        onPurchaseComplete: () => getMedia(),
      );
    } else {
      return VideoPurchaseButton(
        video: media!.video,
        onPurchaseComplete: () => getMedia(),
      );
    }
  }

  String _getPurchaseAmount() {
    switch (media?.accessReason) {
      case 'LOCKED_PREMIUM_VIDEO':
        return "${media?.video.currency}${(media?.video.price ?? 0).toStringAsFixed(2)}";
      case 'LOCKED_CHANNEL_SUBSCRIPTION_REQUIRED':
        return "${media?.channel.subscriptionCurrency}${(media?.channel.subscriptionPrice ?? 0).toStringAsFixed(2)}";
      case 'LOCKED_PLAYLIST_PURCHASE_REQUIRED':
        return "${media?.playlist.currency}${(media?.playlist.price ?? 0).toStringAsFixed(2)}";
      default:
        return "USD0";
    }
  }

  void _goToVideoPlayer() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TeseVideoPlayerWidget(video: widget.video, media: media!),
      ),
    );
  }

  void _goToAudioPlayer() {
    if (kDebugMode) {
      print("going to player");
    }
    try {
      // teseAudioHandler.prepareMedia(widget.video, media!);
      teseAudioHandler.stop();
      teseAudioHandler.setVideo(media!.video, [media!.video]);

      Navigator.pushReplacementNamed(
        context,
        '/TeseAudoPlayer',
        // arguments: {
        //   'ads': media?.ads ?? [],
        //   'video': widget.video,
        //   "videos": [widget.video],
        // },
      );
    } catch (e, c) {
      if (kDebugMode) {
        print(c);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // API in flight (initial load or retry after payment).
    if (_loading) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // Thumbnail as background so the transition feels instant.
            if (widget.video.thumbnailUrl != null)
              Positioned.fill(
                child: CachedNetworkImage(
                  imageUrl: widget.video.thumbnailUrl!,
                  fit: BoxFit.cover,
                  color: Colors.black.withOpacity(0.55),
                  colorBlendMode: BlendMode.darken,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            // Back button.
            SafeArea(
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            // Spinner.
            const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF00D285),
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      );
    }

    // Locked audio — preview playing or just ended.
    if (media != null &&
        media!.hasAccess != true &&
        widget.video.isAudio == true) {
      if (!_previewEnded) {
        return _buildAudioPreviewScreen();
      }
      // Preview ended → fall through to paywall below.
    }

    // API returned — no access.
    if (media != null && media!.hasAccess != true) {
      return TesePremiumPaywall(
        onExit: () => Navigator.pop(context),
        reason: media?.accessReason ?? "",
        isAudio: widget.video.isAudio == true,
        hasTrailer: widget.video.trailer != null,
        watchTrailer: () => Navigator.pushNamed(
          context,
          '/VideoTrailer',
          arguments: {'video': widget.video},
        ),
        purchaseButton: _buildPurchaseButton(),
        videoTitle: widget.video.title ?? "",
        price: _getPurchaseAmount(),
        currency: widget.video.currency ?? "USD",
        thumbnailUrl: widget.video.thumbnailUrl ?? "",
      );
    }

    // Access granted — show media loader while navigation completes.
    return TeseMediaLoader(onExit: () => Navigator.pop(context));
  }

  Widget _buildAudioPreviewScreen() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final remaining = _previewSeconds - _previewElapsed;
    final video = media!.video;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Blurred thumbnail background ──
          if (video.thumbnailUrl != null)
            Positioned.fill(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: CachedNetworkImage(
                  imageUrl: video.thumbnailUrl!,
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.55),
                  colorBlendMode: BlendMode.darken,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),

          // ── Content ──
          SafeArea(
            child: Column(
              children: [
                // Back + skip
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new,
                            color: Colors.white),
                        onPressed: () {
                          _lockPreview();
                          Navigator.pop(context);
                        },
                      ),
                      TextButton(
                        onPressed: _lockPreview,
                        child: const Text(
                          'Skip preview',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Album art placeholder
                Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.white12,
                    image: video.thumbnailUrl != null
                        ? DecorationImage(
                            image: CachedNetworkImageProvider(
                                video.thumbnailUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: video.thumbnailUrl == null
                      ? const Icon(Icons.music_note,
                          size: 72, color: Colors.white38)
                      : null,
                ),

                const SizedBox(height: 24),

                // Title + artist
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      Text(
                        video.title ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        video.artist?.fullname ?? '',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 15),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Preview badge + countdown
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D285).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: const Color(0xFF00D285)
                            .withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.headphones,
                          color: Color(0xFF00D285), size: 16),
                      const SizedBox(width: 6),
                      Text(
                        _previewPlaying
                            ? '$remaining sec preview remaining'
                            : 'Loading preview…',
                        style: const TextStyle(
                          color: Color(0xFF00D285),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _previewProgress,
                      minHeight: 4,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF00D285)),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Play / Pause
                StreamBuilder<PlaybackState>(
                  stream: teseAudioHandler.playbackState,
                  builder: (context, snapshot) {
                    final playing = snapshot.data?.playing ?? false;
                    return GestureDetector(
                      onTap: () {
                        if (playing) {
                          teseAudioHandler.pause();
                        } else {
                          teseAudioHandler.play();
                        }
                      },
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          color: Color(0xFF00D285),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.black,
                          size: 36,
                        ),
                      ),
                    );
                  },
                ),

                const Spacer(),

                // Purchase prompt
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  child: Column(
                    children: [
                      Text(
                        'Enjoying the preview?',
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Get full access to listen to the complete song.',
                        style: TextStyle(color: Colors.white38, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      _buildPurchaseButton(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> showAdultContentWarning({
    required BuildContext context,
    required String message,
    required String imageUrl,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color teseGreen = const Color(0xFF00D285);

    return showDialog<bool>(
      context: context,
      barrierDismissible: false, // Force a choice
      builder: (BuildContext context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5), // Premium blur effect
          child: AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            contentPadding: const EdgeInsets.all(20),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. The Icon/Image from URL
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: teseGreen.withOpacity(0.1),
                  ),
                  child: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          const CircularProgressIndicator(strokeWidth: 2),
                      errorWidget: (context, url, error) => Icon(
                        Icons.warning_amber_rounded,
                        size: 40,
                        color: teseGreen,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 2. The Warning Title
                const Text(
                  "Adult Content Warning",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 12),

                // 3. The Custom Message
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 24),

                // 4. Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text(
                          "Go Back",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teseGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text("Continue"),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
