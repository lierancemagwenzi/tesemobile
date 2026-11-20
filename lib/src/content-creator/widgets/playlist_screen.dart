// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'package:mvc_pattern/mvc_pattern.dart';
// import 'package:smacredit/src/content-creator/controller/creator_controller.dart';
// import 'package:smacredit/src/content-creator/models/channel_model.dart';
// import 'package:smacredit/src/repositories/user_repository.dart';
// import 'package:smacredit/src/utils/xhelper.dart';
// import 'package:smacredit/src/widgets/CustomOverlay.dart';

// class UnifiedPlaylistScreen extends StatefulWidget {
//   final Playlist playlist;
//   final Channel channel;
//   const UnifiedPlaylistScreen({
//     super.key,
//     required this.playlist,
//     required this.channel,
//   });

//   @override
//   StateMVC<UnifiedPlaylistScreen> createState() =>
//       _UnifiedPlaylistScreenState();
// }

// class _UnifiedPlaylistScreenState extends StateMVC<UnifiedPlaylistScreen> {
//   late CreatorController _con;

//   _UnifiedPlaylistScreenState() : super(CreatorController()) {
//     _con = controller as CreatorController;
//   }

//   @override
//   void initState() {
//     super.initState();
//     _con.listenForPlaylist(widget.playlist.id);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return CustomOverlay(
//       loading: _con.loading,
//       child: Scaffold(
//         backgroundColor: const Color(0xFFF0F2F5), // Standard FB Grey
//         appBar: AppBar(
//           backgroundColor: Colors.white,
//           elevation: 0.5,
//           leading: InkWell(
//             onTap: () {
//               Navigator.pop(context);
//             },

//             child: const Icon(Icons.arrow_back, color: Colors.black),
//           ),
//           title: const Text(
//             "Playlist Details",
//             style: TextStyle(
//               color: Colors.black,
//               fontSize: 17,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           actions: [
//             IconButton(
//               icon: const Icon(Icons.edit_outlined, color: Colors.black),
//               onPressed: () {
//                 Navigator.pushNamed(
//                   context,
//                   '/UpdatePlaylist',
//                   arguments: _con.playlist,
//                 ).then((v) {
//                   _con.listenForPlaylist(widget.playlist.id);
//                 });
//               },
//             ),
//             // IconButton(
//             //   icon: const Icon(Icons.more_horiz, color: Colors.black),
//             //   onPressed: () {},
//             // ),
//           ],
//         ),
//         body: _con.playlist == null
//             ? SizedBox.shrink()
//             : Padding(
//                 padding: const EdgeInsets.all(8.0),
//                 child: RefreshIndicator(
//                   onRefresh: () async {
//                     _con.listenForPlaylist(widget.playlist.id);
//                   },
//                   child: CustomScrollView(
//                     slivers: [
//                       // 1. PLAYLIST HEADER & ABOUT SECTION
//                       SliverToBoxAdapter(child: _buildPlaylistAboutSection()),

//                       // 2. ADD VIDEO ACTION BAR
//                       SliverToBoxAdapter(
//                         child: _buildCreateVideoButton(context),
//                       ),

//                       // 3. VIDEOS LIST HEADER
//                       const SliverPadding(
//                         padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
//                         sliver: SliverToBoxAdapter(
//                           child: Text(
//                             "Videos",
//                             style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),
//                       ),

//                       SliverToBoxAdapter(child: PostUploadDisclaimer()),

//                       if (_con.playlist?.videos?.isEmpty == true) ...[
//                         SliverPadding(
//                           padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
//                           sliver: SliverToBoxAdapter(
//                             child: Column(
//                               children: [
//                                 _buildContentPlaceholder(),

//                                 const SizedBox(height: 30),

//                                 // --- Playlists Section ---

//                                 // Create Playlist Button (Theme Gradient)
//                                 const SizedBox(height: 20),
//                               ],
//                             ),
//                           ),
//                         ),

//                         // Content Placeholder
//                       ],

//                       // 4. VIDEO FEED (MAPS TO YOUR SQL SCHEMA)
//                       _buildVideoFeedList(),

//                       // Extra padding at the bottom
//                       const SliverToBoxAdapter(child: SizedBox(height: 40)),
//                     ],
//                   ),
//                 ),
//               ),
//       ),
//     );
//   }

//   Widget _buildContentPlaceholder() {
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.symmetric(vertical: 40),
//       decoration: BoxDecoration(
//         color: Colors.grey.shade50,
//         borderRadius: BorderRadius.circular(15),
//         border: Border.all(
//           color: Colors.grey.shade200,
//           style: BorderStyle.solid,
//         ),
//       ),
//       child: const Column(
//         children: [
//           Icon(Icons.video_library_outlined, color: Colors.grey, size: 40),
//           SizedBox(height: 10),
//           Text("No content uploaded yet", style: TextStyle(color: Colors.grey)),
//         ],
//       ),
//     );
//   }

//   // --- PLAYLIST ABOUT SECTION ---
//   Widget _buildPlaylistAboutSection() {
//     return Container(
//       color: Colors.white,
//       padding: const EdgeInsets.all(16),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Banner Thumbnail
//           ClipRRect(
//             borderRadius: BorderRadius.circular(12),
//             child: Image.network(
//               _con.playlist?.thumbnailUrl ?? '',
//               headers: {'Cookie': cloudFrontCookieNotifier.value},
//               height: 180,
//               width: double.infinity,
//               fit: BoxFit.cover,
//             ),
//           ),
//           const SizedBox(height: 16),
//           Text(
//             _con.playlist?.title ?? '',
//             style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             _con.playlist?.description ?? '',
//             style: TextStyle(color: Colors.black87, fontSize: 15, height: 1.4),
//           ),
//           const Divider(height: 30),
//           // Metadata from SQL Fields
//           _buildMetaRow(
//             Icons.public,
//             "Visibility",
//             _con.playlist?.isPublic == true ? "Public" : "Private",
//           ),
//           _buildMetaRow(
//             Icons.monetization_on_outlined,
//             "Access",
//             "${_con.playlist?.type ?? ''} (${_con.playlist?.currency} ${_con.playlist?.price?.toStringAsFixed(2) ?? 0.00})",
//           ),
//           _buildMetaRow(
//             Icons.calendar_today_outlined,
//             "Created",
//             formatVideoDate(_con.playlist?.createdAt),
//           ),
//         ],
//       ),
//     );
//   }

//   String formatVideoDate(DateTime? date) {
//     if (date == null) {
//       return 'A time ago';
//     }
//     final now = DateTime.now();
//     final today = DateTime(now.year, now.month, now.day);
//     final yesterday = DateTime(now.year, now.month, now.day - 1);
//     final dateToCheck = DateTime(date.year, date.month, date.day);

//     if (dateToCheck == today) {
//       return "Today at ${DateFormat('jm').format(date)}"; // e.g., Today at 2:30 PM
//     } else if (dateToCheck == yesterday) {
//       return "Yesterday at ${DateFormat('jm').format(date)}"; // e.g., Yesterday at 10:15 AM
//     } else if (now.difference(date).inDays < 7) {
//       return "${now.difference(date).inDays} days ago"; // e.g., 3 days ago
//     } else {
//       return DateFormat('MMM d, yyyy').format(date); // e.g., Mar 22, 2025
//     }
//   }

//   // --- ADD VIDEO BUTTON (FB STYLE) ---
//   Widget _buildAddVideoAction() {
//     return Container(
//       margin: const EdgeInsets.only(top: 10),
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//       color: Colors.white,
//       child: Row(
//         children: [
//           const CircleAvatar(
//             backgroundColor: Color(0xFFE7F3FF),
//             child: Icon(Icons.video_call, color: Color(0xFF1877F2)),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: GestureDetector(
//               onTap: () {
//                 Navigator.pushNamed(
//                   context,
//                   '/AddVideoScreen',
//                   arguments: widget.playlist,
//                 ).then((v) {
//                   _con.listenForPlaylist(widget.playlist.id);
//                 });
//                 // Navigate to Video Creation
//               },
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 16,
//                   vertical: 10,
//                 ),
//                 decoration: BoxDecoration(
//                   color: Colors.green,
//                   border: Border.all(color: Colors.grey.shade300),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: const Text(
//                   "Add a video to this playlist...",
//                   style: TextStyle(color: Colors.white),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildCreateVideoButton(BuildContext context) {
//     return Container(
//       width: double.infinity,
//       height: 50,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(12),
//         gradient: const LinearGradient(
//           colors: [Color(0xFF558B4F), Color(0xFFD9CF52)],
//         ),
//       ),
//       child: ElevatedButton.icon(
//         onPressed: () {
//           Navigator.pushNamed(
//             context,
//             '/AddVideoScreen',
//             arguments: widget.playlist,
//           ).then((v) {
//             _con.listenForPlaylist(widget.playlist.id);
//           });
//         },
//         icon: const Icon(Icons.add_circle_outline, color: Colors.white),
//         label: const Text(
//           "Add Video",
//           style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//         ),
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.transparent,
//           shadowColor: Colors.transparent,
//         ),
//       ),
//     );
//   }

//   // --- VIDEO FEED LIST ---
//   Widget _buildVideoFeedList() {
//     return SliverList(
//       delegate: SliverChildBuilderDelegate(
//         (context, index) {
//           Video video = _con.playlist!.videos![index];
//           return Container(
//             margin: const EdgeInsets.only(bottom: 8),
//             color: Colors.white,
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Stack(
//                   children: [
//                     InkWell(
//                       onTap: () {
//                         if (video.jobStatus?.toLowerCase() == "complete") {
//                           Navigator.pushNamed(
//                             context,
//                             '/VideoDetails',
//                             arguments: {
//                               'video': video,
//                               'playlist': _con.playlist,
//                               'channel': widget.channel,
//                             },
//                           );
//                         }
//                       },
//                       child: Image.network(
//                         video.thumbnailUrl ?? '',
//                         // headers: {'Cookie': cloudFrontCookieNotifier.value},
//                         height: 200,
//                         width: double.infinity,
//                         fit: BoxFit.cover,
//                         errorBuilder: (context, error, stackTrace) {
//                           return Container(
//                             height: 200,
//                             width: double.infinity,
//                             color: Colors.grey[300],
//                             child: const Icon(
//                               Icons.broken_image,
//                               color: Colors.grey,
//                               size: 50,
//                             ),
//                           );
//                         },
//                       ),
//                     ),
//                     Positioned(
//                       bottom: 10,
//                       right: 10,
//                       child: Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 6,
//                           vertical: 2,
//                         ),
//                         color: Colors.black.withOpacity(0.8),
//                         child: Text(
//                           UtilsHelper.formatLongDuration(
//                             video.durationSeconds ?? 0,
//                           ),
//                           style: TextStyle(color: Colors.white, fontSize: 12),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 GestureDetector(
//                   onTap: () {
//                     if (video.jobStatus?.toLowerCase() == "complete") {
//                       Navigator.pushNamed(
//                         context,
//                         '/UpdateVideoScreen',
//                         arguments: {
//                           'video': video,
//                           'playlist': _con.playlist,
//                           'channel': widget.channel,
//                         },
//                       ).then((e) {
//                         _con.listenForPlaylist(widget.playlist.id);
//                       });
//                     }
//                   },
//                   child: Padding(
//                     padding: const EdgeInsets.all(12),
//                     child: Row(
//                       children: [
//                         Expanded(
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 video.title ?? '',
//                                 style: const TextStyle(
//                                   fontWeight: FontWeight.bold,
//                                   fontSize: 16,
//                                 ),
//                               ),

//                               Text(
//                                 'Processing Status: ${video.jobStatus ?? ''}',
//                                 style: const TextStyle(
//                                   fontWeight: FontWeight.normal,
//                                   fontSize: 16,
//                                 ),
//                               ),
//                               // Text(
//                               //   "1.2K views • Published ${formatVideoDate(video.updatedAt)}",
//                               //   style: TextStyle(
//                               //     color: Colors.grey,
//                               //     fontSize: 13,
//                               //   ),
//                               // ),
//                             ],
//                           ),
//                         ),
//                         if (video.jobStatus?.toLowerCase() == "complete")
//                           const Icon(Icons.edit, color: Colors.grey),
//                       ],
//                     ),
//                   ),
//                 ),
//                 // const Divider(height: 1),
//                 // _buildSocialActions(),
//               ],
//             ),
//           );
//         },
//         childCount: _con.playlist?.videos?.length ?? 0, // Dummy video count
//       ),
//     );
//   }

//   // --- HELPERS ---

//   Widget _buildMetaRow(IconData icon, String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8.0),
//       child: Row(
//         children: [
//           Icon(icon, size: 18, color: Colors.grey.shade600),
//           const SizedBox(width: 10),
//           Text(
//             "$label: ",
//             style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
//           ),
//           Text(
//             value,
//             style: const TextStyle(color: Colors.black87, fontSize: 14),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSocialActions() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceAround,
//       children: [
//         TextButton.icon(
//           onPressed: () {},
//           icon: const Icon(Icons.thumb_up_alt_outlined, size: 18),
//           label: const Text("Like"),
//         ),
//         TextButton.icon(
//           onPressed: () {},
//           icon: const Icon(Icons.chat_bubble_outline, size: 18),
//           label: const Text("Comment"),
//         ),
//         TextButton.icon(
//           onPressed: () {},
//           icon: const Icon(Icons.share_outlined, size: 18),
//           label: const Text("Share"),
//         ),
//       ],
//     );
//   }
// }

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/src/content-creator/controller/creator_controller.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/content-creator/widgets/create_short_video.dart';
import 'package:smacredit/src/content-creator/widgets/video_description.dart';
import 'package:smacredit/src/utils/xhelper.dart';
import 'package:smacredit/src/widgets/CustomOverlay.dart';
import 'package:smacredit/src/brand/app_brand.dart';

class UnifiedPlaylistScreen extends StatefulWidget {
  final Playlist playlist;
  final Channel channel;
  const UnifiedPlaylistScreen({
    super.key,
    required this.playlist,
    required this.channel,
  });

  @override
  StateMVC<UnifiedPlaylistScreen> createState() =>
      _UnifiedPlaylistScreenState();
}

class _UnifiedPlaylistScreenState extends StateMVC<UnifiedPlaylistScreen> {
  late CreatorController _con;

  _UnifiedPlaylistScreenState() : super(CreatorController()) {
    _con = controller as CreatorController;
  }

  @override
  void initState() {
    super.initState();
    _con.listenForPlaylist(widget.playlist.id);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CustomOverlay(
      loading: _con.loading,
      child: Scaffold(
        backgroundColor: isDark ? Colors.black : const Color(0xFFF9F9F9),
        appBar: AppBar(
          backgroundColor: isDark ? Colors.black : Colors.white,
          elevation: 0.5,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back,
              color: isDark ? Colors.white : Colors.black,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            "Playlist Details",
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                Icons.edit_outlined,
                color: isDark ? Colors.white : Colors.black,
              ),
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/UpdatePlaylist',
                  arguments: _con.playlist,
                ).then((v) {
                  _con.listenForPlaylist(widget.playlist.id);
                });
              },
            ),
          ],
        ),
        body: _con.playlist == null
            ? const SizedBox.shrink()
            : RefreshIndicator(
                onRefresh: () async {
                  _con.listenForPlaylist(widget.playlist.id);
                },
                child: CustomScrollView(
                  slivers: [
                    // 1. PLAYLIST HEADER
                    SliverToBoxAdapter(
                      child: _buildPlaylistAboutSection(isDark),
                    ),

                    // 2. ADD VIDEO BUTTON
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: _buildCreateVideoButton(context),
                      ),
                    ),

                    // 3. DISCLAIMER
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: PostUploadDisclaimer(),
                      ),
                    ),

                    // 4. VIDEOS HEADER
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          "Content",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    ),

                    // 5. EMPTY STATE OR LIST
                    if (_con.playlist?.videos?.isEmpty == true)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: _buildContentPlaceholder(isDark),
                        ),
                      )
                    else
                      _buildVideoFeedList(isDark),

                    const SliverToBoxAdapter(child: SizedBox(height: 60)),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildPlaylistAboutSection(bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF121212) : Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              _con.playlist?.thumbnailUrl ?? '',
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _con.playlist?.title ?? '',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _con.playlist?.description ?? '',
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black87,
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const Divider(height: 40),
          _buildMetaRow(
            Icons.public,
            "Visibility",
            _con.playlist?.isPublic == true ? "Public" : "Private",
            isDark,
          ),
          _buildMetaRow(
            Icons.monetization_on_outlined,
            "Access",
            "${_con.playlist?.type} (${_con.playlist?.currency} ${_con.playlist?.price?.toStringAsFixed(2)})",
            isDark,
          ),

          _buildMetaRow(
            Icons.mic,
            "Playlist Type",
            _con.playlist?.isAudio == true ? 'Audio' : 'Video',
            isDark,
          ),
          _buildMetaRow(
            Icons.calendar_today_outlined,
            "Created",
            formatVideoDate(_con.playlist?.createdAt),
            isDark,
          ),

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Mobile Only',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            subtitle: Text(
              _con.playlist?.mobileOnly == true
                  ? 'Enabled — web access is blocked. Exclusive content is protected from unauthorised browser access.'
                  : 'Restrict this playlist to the mobile app only. Recommended for exclusive content to prevent unauthorised web access.',
              style: TextStyle(
                color: isDark ? Colors.white54 : Colors.black54,
                fontSize: 12,
              ),
            ),
            value: _con.playlist?.mobileOnly ?? false,
            activeColor: const Color(0xFF00D285),
            onChanged: (value) async {
              final updated = await _con.setPlaylistMobileOnly({
                'id': _con.playlist!.id,
                'mobile_only': value,
              });
              if (updated != null) {
                _con.listenForPlaylist(widget.playlist.id);
              }
            },
          ),
          if (_con.playlist?.type == 'paid' &&
              _con.playlist?.isAudio != true &&
              (_con.playlist?.shortsOnly == true ||
               (_con.playlist?.videos?.any((v) => v.isShort == true) ?? false) ||
               (_con.playlist?.videos?.length ?? 0) > 1)) ...[
            _FreePreviewSetter(
              playlist: _con.playlist!,
              onApply: (count) async {
                final ok = await _con.setPlaylistShortPreviews({
                  'playlist_id': _con.playlist!.id,
                  'count': count,
                });
                if (!context.mounted) return;
                if (ok) {
                  _con.listenForPlaylist(widget.playlist.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('First $count video${count == 1 ? '' : 's'} set as free preview'),
                      backgroundColor: AppBrand.primary,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to update free previews'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
            ),
            _FreePreviewExplainerBanner(isDark: isDark),
          ],
          const SizedBox(height: 10),
          ViewEarningsButton(
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor:
                    Colors.transparent, // Required for the glass effect
                isScrollControlled: true,
                builder: (context) => VideoEarningsSheet(
                  totalEarnings: (_con.playlist?.total_earnings ?? 0)
                      .toDouble(),
                  totalSales: (_con.playlist?.total_sales ?? 0),
                  monthlyEarnings: (_con.playlist?.monthly_earnings ?? 0)
                      .toDouble(),
                  monthlySales: (_con.playlist?.monthly_sales ?? 0),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVideoFeedList(bool isDark) {
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        Video video = _con.playlist!.videos![index];
        bool isComplete = video.jobStatus?.toLowerCase() == "complete";

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white10 : Colors.grey.shade200,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  InkWell(
                    onTap: () {
                      if (isComplete) {
                        Navigator.pushNamed(
                          context,
                          '/VideoDetails',
                          arguments: {
                            'video': video,
                            'playlist': _con.playlist,
                            'channel': widget.channel,
                          },
                        );
                      }
                    },
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      child:
                          widget.playlist.isAudio == true &&
                              video.thumbnailUrl == null
                          ? Container(
                              child: Icon(Icons.music_note, size: 50),
                              height: 180,
                              width: double.infinity,
                            )
                          : Image.network(
                              video.thumbnailUrl ?? '',
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => Container(
                                height: 180,
                                width: double.infinity,
                                color: Colors.grey[300],
                                child: widget.playlist.isAudio == true
                                    ? Icon(Icons.music_note, size: 50)
                                    : Icon(Icons.broken_image),
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        UtilsHelper.formatLongDuration(
                          video.durationSeconds ?? 0,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ListTile(
                onTap: () {
                  if (isComplete) {
                    final videos = _con.playlist!.videos!;
                    final canSetFreePreview = index == 0 ||
                        (videos[index - 1].isFreePreview == true);
                    Navigator.pushNamed(
                      context,
                      '/UpdateVideoScreen',
                      arguments: {
                        'video': video,
                        'playlist': _con.playlist,
                        'channel': widget.channel,
                        'canSetFreePreview': canSetFreePreview,
                      },
                    ).then((e) => _con.listenForPlaylist(widget.playlist.id));
                  }
                },
                title: Text(
                  video.title ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ProcessingStatusBadge(
                      status: video.status,
                      jobStatus: video.jobStatus,
                      processingError: video.processingError,
                    ),
                    const SizedBox(height: 4),
                    _VisibilityBadge(visibility: video.visibility),
                    if (video.isFreePreview == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.lock_open_rounded, size: 13, color: AppBrand.primary),
                            const SizedBox(width: 4),
                            Text(
                              'Free Preview',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppBrand.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (video.mobileOnly == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.phone_android, size: 13, color: Color(0xFF00D285)),
                            const SizedBox(width: 4),
                            const Text(
                              'Mobile Only',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF00D285),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                trailing: isComplete
                    ? const Icon(Icons.edit_note, color: Colors.grey)
                    : const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
              ),
            ],
          ),
        );
      }, childCount: _con.playlist?.videos?.length ?? 0),
    );
  }

  Widget _buildCreateVideoButton(BuildContext context) {
    // Audio playlists — single Add Audio button
    if (widget.playlist.isAudio == true) {
      return _primaryButton(
        label: 'Add Audio',
        icon: Icons.music_note,
        onTap: () => Navigator.pushNamed(
          context,
          '/AddVideoScreen',
          arguments: widget.playlist,
        ).then((_) => _con.listenForPlaylist(widget.playlist.id)),
      );
    }

    // Shorts-only playlist — only allow shorts
    if (widget.playlist.shortsOnly == true) {
      return _shortButton(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AddShortVideoScreen(playlist: widget.playlist),
          ),
        ).then((_) => _con.listenForPlaylist(widget.playlist.id)),
      );
    }

    // Mixed playlist — allow both videos and shorts
    return Row(
      children: [
        Expanded(
          child: _primaryButton(
            label: 'Add Video',
            icon: Icons.video_call_rounded,
            onTap: () => Navigator.pushNamed(
              context,
              '/AddVideoScreen',
              arguments: widget.playlist,
            ).then((_) => _con.listenForPlaylist(widget.playlist.id)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _shortButton(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddShortVideoScreen(playlist: widget.playlist),
              ),
            ).then((_) => _con.listenForPlaylist(widget.playlist.id)),
          ),
        ),
      ],
    );
  }

  Widget _primaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 55,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: [AppBrand.primary, Color(0xFFBCCB4F)],
        ),
      ),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white, size: 20),
        label: Text(
          label,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
        ),
      ),
    );
  }

  Widget _shortButton({required VoidCallback onTap}) {
    return SizedBox(
      height: 55,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(Icons.video_camera_back_outlined,
            color: AppBrand.primary, size: 20),
        label: Text(
          'Add Short',
          style: TextStyle(
              color: AppBrand.primary,
              fontWeight: FontWeight.bold,
              fontSize: 15),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppBrand.primary, width: 1.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildMetaRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppBrand.primary),
          const SizedBox(width: 12),
          Text(
            "$label: ",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: isDark ? Colors.white70 : Colors.black,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContentPlaceholder(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey.shade200,
        ),
      ),
      child: const Column(
        children: [
          Icon(Icons.video_library_outlined, color: Colors.grey, size: 48),
          SizedBox(height: 12),
          Text(
            "No content uploaded yet",
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String formatVideoDate(DateTime? date) {
    if (date == null) return 'A time ago';
    return DateFormat('MMM d, yyyy').format(date);
  }
}

class _FreePreviewSetter extends StatefulWidget {
  final Playlist playlist;
  final void Function(int count) onApply;

  const _FreePreviewSetter({required this.playlist, required this.onApply});

  @override
  State<_FreePreviewSetter> createState() => _FreePreviewSetterState();
}

class _FreePreviewSetterState extends State<_FreePreviewSetter> {
  late int _selectedCount;

  @override
  void initState() {
    super.initState();
    final currentFreeCount =
        widget.playlist.videos?.where((v) => v.isFreePreview == true).length ?? 1;
    _selectedCount = currentFreeCount.clamp(1, _maxCount);
  }

  int get _maxCount => (widget.playlist.videos?.length ?? 1).clamp(1, 20);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = AppBrand.primary;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: green.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_open_rounded, color: green, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Free preview episodes',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ),
          DropdownButton<int>(
            value: _selectedCount,
            underline: const SizedBox.shrink(),
            dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            items: List.generate(
              _maxCount,
              (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}')),
            ),
            onChanged: (v) { if (v != null) setState(() => _selectedCount = v); },
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => widget.onApply(_selectedCount),
            style: TextButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

// Translates the backend's raw video.status ('uploaded'/'processing'/'checking'/'ready') +
// job_status ('PENDING'/'CHECKING'/'COMPLETE') + processing_error into one clear label for the
// creator — the two raw fields alone are confusing (e.g. status:'uploaded' actually means the
// file is up AND transcoding has started, not "just uploaded"), so this is the single place that
// maps backend lifecycle state to what the creator actually needs to know: hasn't uploaded yet,
// still uploading, still processing, hit an error (and is being retried), or ready to play.
class _ProcessingStatusBadge extends StatelessWidget {
  final String? status;
  final String? jobStatus;
  final String? processingError;

  const _ProcessingStatusBadge({this.status, this.jobStatus, this.processingError});

  @override
  Widget build(BuildContext context) {
    final s = (status ?? '').toLowerCase();
    final j = (jobStatus ?? '').toUpperCase();
    final hasError = processingError != null && processingError!.trim().isNotEmpty;

    final IconData icon;
    final String label;
    final Color color;

    if (j == 'COMPLETE' || s == 'ready') {
      icon = Icons.check_circle_outline_rounded;
      label = 'Ready';
      color = AppBrand.primary;
    } else if (hasError) {
      icon = Icons.error_outline_rounded;
      label = 'Processing error — retrying';
      color = Colors.redAccent;
    } else if (s == 'processing' || s == 'checking') {
      icon = Icons.cloud_upload_outlined;
      label = 'Uploading video…';
      color = Colors.orange;
    } else if (s == 'uploaded') {
      icon = Icons.autorenew_rounded;
      label = 'Processing video…';
      color = Colors.orange;
    } else {
      icon = Icons.hourglass_empty_rounded;
      label = 'Pending upload';
      color = Colors.grey;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              processingError!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ),
      ],
    );
  }
}

class _VisibilityBadge extends StatelessWidget {
  final String? visibility;
  const _VisibilityBadge({this.visibility});

  @override
  Widget build(BuildContext context) {
    final v = (visibility ?? '').toLowerCase();
    final IconData icon;
    final String label;
    final Color color;

    if (v == 'visible') {
      icon = Icons.visibility_outlined;
      label = 'Visible';
      color = const Color(0xFF00D285);
    } else {
      icon = Icons.visibility_off_outlined;
      label = 'Not Visible';
      color = Colors.grey;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class PostUploadDisclaimer extends StatelessWidget {
  const PostUploadDisclaimer({super.key});

  // Theme Colors
  final Color brandGreen = const Color(0xFF00D285);
  final Color primaryDark = const Color(0xFF1A0B2E);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05), // Glass effect
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: brandGreen.withOpacity(0.2), // Subtle green border
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: brandGreen.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.info_outline_rounded,
                        color: brandGreen,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Post-Upload Guide",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 15,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _bulletPoint(
                  "Preview & Update: ",
                  "Only available once the job status is COMPLETE.",
                ),
                _bulletPoint(
                  "Visibility: ",
                  "Videos are HIDDEN by default. Use the 'Edit' icon in settings to make them public.",
                ),
                _bulletPoint(
                  "Pricing: ",
                  "Changes won't affect active sessions. New prices apply on the next play.",
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bulletPoint(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Icon(
              Icons.check_circle_outline,
              color: brandGreen,
              size: 14,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 13,
                  height: 1.5,
                ),
                children: [
                  TextSpan(
                    text: title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  TextSpan(text: description),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FreePreviewExplainerBanner extends StatelessWidget {
  final bool isDark;
  const _FreePreviewExplainerBanner({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12, bottom: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF00D285).withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF00D285).withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.local_fire_department,
              color: Color(0xFF00D285), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Free Preview Episodes',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Let viewers watch the first few videos for free to get them hooked — then prompt them to pay to unlock the full series.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
