import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:smacredit/client/downloads/download_record.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class OfflineShortsPlayerScreen extends StatefulWidget {
  final List<DownloadRecord> records;
  final int initialIndex;

  const OfflineShortsPlayerScreen({
    super.key,
    required this.records,
    required this.initialIndex,
  });

  @override
  State<OfflineShortsPlayerScreen> createState() =>
      _OfflineShortsPlayerScreenState();
}

class _OfflineShortsPlayerScreenState extends State<OfflineShortsPlayerScreen> {
  late final PageController _pageController;
  late Directory _directory;
  bool _directoryReady = false;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _pageController.addListener(() {
      final page = _pageController.page?.round() ?? 0;
      if (page != _currentIndex && mounted) {
        setState(() => _currentIndex = page);
      }
    });
    _resolveDirectory();
  }

  Future<void> _resolveDirectory() async {
    final dir = Platform.isIOS
        ? await getApplicationDocumentsDirectory()
        : await getExternalStorageDirectory();
    if (!mounted) return;
    setState(() {
      _directory = dir!;
      _directoryReady = true;
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Full-screen pager ──
          if (_directoryReady)
            PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              itemCount: widget.records.length,
              itemBuilder: (ctx, i) => _OfflineShortItem(
                key: ValueKey(widget.records[i].videoId),
                record: widget.records[i],
                directory: _directory,
                isActive: i == _currentIndex,
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF00D285)),
            ),

          // ── Back button + title ──
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      'Moto · Offline',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Page counter (top-right) ──
          if (widget.records.length > 1)
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12, right: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_currentIndex + 1} / ${widget.records.length}',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Individual offline short item ───────────────────────────────────────────

class _OfflineShortItem extends StatefulWidget {
  final DownloadRecord record;
  final Directory directory;
  final bool isActive;

  const _OfflineShortItem({
    super.key,
    required this.record,
    required this.directory,
    required this.isActive,
  });

  @override
  State<_OfflineShortItem> createState() => _OfflineShortItemState();
}

class _OfflineShortItemState extends State<_OfflineShortItem> {
  VideoPlayerController? _vpc;
  bool _initialized = false;
  bool _disposed = false;
  bool _isPlaying = false;
  bool _showPlayIcon = false;
  bool _fileNotFound = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _initPlayer();
  }

  @override
  void didUpdateWidget(_OfflineShortItem old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !_initialized) {
      _initPlayer();
    } else if (widget.isActive && _vpc != null) {
      try { _vpc!.play(); } catch (_) {}
      if (mounted) setState(() => _isPlaying = true);
    } else if (!widget.isActive && _vpc != null) {
      try { _vpc!.pause(); } catch (_) {}
      if (mounted) setState(() => _isPlaying = false);
    }
  }

  Future<void> _initPlayer() async {
    final filePath = '${widget.directory.path}/${widget.record.fileName}';
    final file = File(filePath);
    if (!await file.exists()) {
      if (mounted) setState(() => _fileNotFound = true);
      return;
    }

    final vpc = VideoPlayerController.file(file);
    try {
      await vpc.initialize();
      if (!mounted || _disposed) { vpc.dispose(); return; }
      await vpc.setLooping(true);
      if (widget.isActive) await vpc.play();
    } catch (e) {
      debugPrint('OfflineShortItem init error: $e');
      vpc.dispose();
      return;
    }

    if (mounted && !_disposed) {
      setState(() {
        _vpc = vpc;
        _initialized = true;
        _isPlaying = widget.isActive;
      });
    } else {
      vpc.dispose();
    }
  }

  void _togglePlayPause() {
    if (!_initialized || _vpc == null) return;
    final nowPlaying = !_isPlaying;
    setState(() {
      _isPlaying = nowPlaying;
      _showPlayIcon = true;
    });
    try { nowPlaying ? _vpc!.play() : _vpc!.pause(); } catch (_) {}
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted && !_disposed) setState(() => _showPlayIcon = false);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    final v = _vpc;
    _vpc = null;
    try { v?.pause(); } catch (_) {}
    try { v?.dispose(); } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _togglePlayPause,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Video ──
          if (_fileNotFound)
            _buildErrorPlaceholder()
          else if (_initialized && _vpc != null)
            _buildPlayer()
          else
            Container(color: Colors.black),

          // ── Loading indicator ──
          if (!_initialized && !_fileNotFound && widget.isActive)
            const Center(
              child: SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                    color: Color(0xFF00D285), strokeWidth: 3),
              ),
            ),

          // ── Gradient overlay (matches _GradientOverlay in shorts_screen) ──
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.75),
                  ],
                  stops: const [0.0, 0.15, 0.65, 1.0],
                ),
              ),
            ),
          ),

          // ── Title + artist ──
          Positioned(
            left: 16,
            right: 16,
            bottom: 36,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.record.videoName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.record.artist != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.record.artist!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(Icons.download_done,
                        color: Color(0xFF00D285), size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Available Offline',
                      style:
                          TextStyle(color: Color(0xFF00D285), fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Play/pause flash icon ──
          if (_showPlayIcon)
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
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
        ],
      ),
    );
  }

  // Identical to _buildPlayer() in shorts_screen.dart
  Widget _buildPlayer() {
    final vpc = _vpc!;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: vpc,
      builder: (_, value, __) {
        final raw = value.size;
        if (raw.width == 0 || raw.height == 0) return const SizedBox.expand();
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

  Widget _buildProgressBar() {
    if (_vpc == null) return const SizedBox.shrink();
    return ValueListenableBuilder<VideoPlayerValue>(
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
    );
  }

  Widget _buildErrorPlaceholder() {
    return Container(
      color: Colors.black,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.white54, size: 48),
          SizedBox(height: 12),
          Text(
            'File not found',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
