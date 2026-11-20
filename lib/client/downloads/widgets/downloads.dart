import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:smacredit/client/downloads/download_record.dart';
import 'package:smacredit/client/downloads/downloaddb.dart';
import 'package:smacredit/client/downloads/file_helper.dart';
import 'package:smacredit/client/downloads/service.dart';
import 'package:smacredit/client/downloads/storage_helper.dart';
import 'package:smacredit/client/players/offline_audio_player.dart';
import 'package:smacredit/client/players/offline_player.dart';
import 'package:smacredit/client/players/offline_shorts_player.dart';
import 'package:storage_space/storage_space.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  Directory? directory;
  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    getDirectory();
  }

  Future<Directory?> getDirectory() async {
    final directory = Platform.isIOS
        ? await getApplicationDocumentsDirectory()
        : await getExternalStorageDirectory();

    setState(() {
      this.directory = directory;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardColor = isDark ? const Color(0xFF1C1C1E) : Colors.white;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Downloads',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: const BackButton(),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            // 1. STORAGE INDICATOR
            _buildStorageCard(isDark),

            // 2. DOWNLOADED VIDEOS LIST
            Expanded(
              child: FutureBuilder<List<DownloadRecord>>(
                future: DownloadDB.getCompletedDownloads(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(
                      child: Text(
                        "Completed videos will appear here. Check your downloads on the system notifications",
                      ),
                    );
                  }

                  final all = snapshot.data!;
                  final videos = all.where((r) => !r.isMusic && !r.isShort).toList();
                  final music = all.where((r) => r.isMusic).toList();
                  final shorts = all.where((r) => r.isShort).toList();

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 32),
                    children: [
                      if (videos.isNotEmpty)
                        _buildSection(
                          icon: Icons.videocam_outlined,
                          label: 'Videos',
                          count: videos.length,
                          color: Colors.blue,
                          isDark: isDark,
                          cardColor: cardColor,
                          items: videos,
                          allRecords: all,
                        ),
                      if (shorts.isNotEmpty)
                        _buildSection(
                          icon: Icons.local_fire_department,
                          label: 'Moto',
                          count: shorts.length,
                          color: Colors.orange,
                          isDark: isDark,
                          cardColor: cardColor,
                          items: shorts,
                          allRecords: all,
                          onPlayAll: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(name: '/OfflineShortsPlayer'),
                              builder: (_) => OfflineShortsPlayerScreen(
                                records: shorts,
                                initialIndex: 0,
                              ),
                            ),
                          ),
                        ),
                      if (music.isNotEmpty)
                        _buildSection(
                          icon: Icons.music_note,
                          label: 'Music',
                          count: music.length,
                          color: const Color(0xFF00D285),
                          isDark: isDark,
                          cardColor: cardColor,
                          items: music,
                          allRecords: all,
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageCard(bool isDark) {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        StorageHelper.getUsedStorageGB(),
        StorageHelper.getDeviceStorageInfo(),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        if (kDebugMode) {
          print("total is ${snapshot.data}");
        }
        final double usedGB = StorageHelper.toGig(snapshot.data![0]);

        if (kDebugMode) {
          print("used ${usedGB}");
        }

        final StorageSpace systemStorage = snapshot.data![1];

        // Total device capacity (e.g. 128GB)
        final int freeBytesOnPhone = systemStorage.free;
        final double progress =
            usedGB / StorageHelper.toGig(freeBytesOnPhone.toDouble());
        // final double totalUsedPercent =
        //     1.0 - (systemStorage.freeSize / systemStorage.totalSize);
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.storage, color: Colors.grey[600], size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        "Storage Used",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),

                  // Displaying formatted string (e.g., "1.24 GB / 10 GB")
                  Text(
                    "${FileSizeFormatter.formatBytes((snapshot.data?[0] ?? 0).toInt())} / ${systemStorage.freeSize}",
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress.clamp(
                  0.0,
                  1.0,
                ), // Ensure it stays between 0 and 1
                backgroundColor: isDark ? Colors.white10 : Colors.grey[200],
                color: const Color(0xFF00D285), // Tese Green
                minHeight: 8,
                borderRadius: BorderRadius.circular(10),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStorageCard1(bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.storage, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  const Text(
                    "Storage Used",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const Text(
                "3.6 GB / 10 GB",
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: 0.36,
            backgroundColor: Colors.grey[200],
            color: const Color(0xFF00D285), // Tese Green
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required bool isDark,
    required Color cardColor,
    required List<DownloadRecord> items,
    required List<DownloadRecord> allRecords,
    VoidCallback? onPlayAll,
  }) {
    final sectionBg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final borderColor = isDark ? Colors.white10 : Colors.black12;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: sectionBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ExpansionTile(
          initiallyExpanded: true,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          // ── Header ──
          leading: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          title: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          iconColor: isDark ? Colors.white54 : Colors.black45,
          collapsedIconColor: isDark ? Colors.white54 : Colors.black45,
          // ── Children ──
          children: [
            // Play All row (Moto only)
            if (onPlayAll != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onPlayAll,
                        icon: Icon(Icons.play_arrow_rounded,
                            size: 18, color: color),
                        label: Text(
                          'Play All',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: color),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: color.withValues(alpha: 0.5)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding:
                              const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Items
            ...items.map(
              (r) => _buildDownloadItem(r, cardColor, isDark,
                  allRecords: allRecords),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadItem(
    DownloadRecord item,
    Color cardColor,
    bool isDark, {
    required List<DownloadRecord> allRecords,
  }) {
    return FutureBuilder<int>(
      future: File("${directory?.path}/${item.fileName}").length(),
      builder: (context, sizeSnapshot) {
        return InkWell(
          onTap: () {
            if (item.isMusic) {
              final musicRecords =
                  allRecords.where((r) => r.isMusic).toList();
              final musicIndex =
                  musicRecords.indexWhere((r) => r.videoId == item.videoId);
              Navigator.push(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: '/OfflineAudioPlayer'),
                  builder: (context) => OfflineAudioPlayerScreen(
                    records: musicRecords,
                    initialIndex: musicIndex < 0 ? 0 : musicIndex,
                  ),
                ),
              );
            } else if (item.isShort) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: '/OfflineShortsPlayer'),
                  builder: (context) => OfflineShortsPlayerScreen(
                    records: [item],
                    initialIndex: 0,
                  ),
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: '/OfflinePlayer'),
                  builder: (context) => OfflinePlayerScreen(
                    videoName: item.videoName,
                    videoId: item.videoId,
                    fileName: item.fileName,
                  ),
                ),
              );
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                // Thumbnail with Play Overlay
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 110,
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        item.isMusic
                            ? Icons.music_note
                            : item.isShort
                                ? Icons.phone_android
                                : Icons.videocam_outlined,
                        color: Colors.grey,
                      ),
                    ),
                    const CircleAvatar(
                      radius: 15,
                      backgroundColor: Colors.white70,
                      child: Icon(Icons.play_arrow, color: Colors.black),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.videoName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.artist != null)
                        Text(
                          item.artist!,
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (item.album != null)
                        Text(
                          item.album!,
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: item.isMusic
                              ? const Color(0xFF00D285).withOpacity(0.15)
                              : item.isShort
                                  ? Colors.orange.withOpacity(0.15)
                                  : Colors.blue.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item.isShort) ...[
                              const Icon(Icons.local_fire_department,
                                  size: 11, color: Colors.orange),
                              const SizedBox(width: 3),
                            ],
                            Text(
                              item.isMusic
                                  ? 'Music'
                                  : item.isShort
                                      ? 'Moto'
                                      : 'Video',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: item.isMusic
                                    ? const Color(0xFF00D285)
                                    : item.isShort
                                        ? Colors.orange
                                        : Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      FutureBuilder<int>(
                        future: File(
                          File("${directory?.path}/${item.fileName}").path,
                        ).length(), // filePath from our previous step
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Text(
                              "Calculating...",
                              style: TextStyle(fontSize: 12),
                            );
                          }

                          // This will now show "450 KB" or "1.2 GB" automatically
                          final String sizeText = FileSizeFormatter.formatBytes(
                            snapshot.data!,
                          );

                          return Row(
                            children: [
                              const Icon(
                                Icons.file_download_outlined,
                                size: 14,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                sizeText,
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                // Delete Button
                IconButton(
                  onPressed: () => _confirmDelete(item),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFFFF3B30),
                  ), // Tese Red
                ),
              ],
            ),
          ),
        );
        ;
      },
    );
  }

  void _confirmDelete(DownloadRecord item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Download?"),
        content: const Text(
          "This video will be removed from your offline storage.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              await DownloadService.deleteDownload(
                item.videoId,
                item.taskId,
                item.videoName,
              );
              setState(() {}); // Refresh list
              Navigator.pop(context);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
