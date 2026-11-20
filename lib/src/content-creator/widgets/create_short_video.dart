import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:path_provider/path_provider.dart';
// Aliased to avoid naming conflict with Flutter's built-in ColorFilter
import 'package:pro_video_editor/pro_video_editor.dart' as pve;
import 'package:smacredit/src/content-creator/controller/creator_controller.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/content-creator/models/content_rating.dart';
import 'package:smacredit/src/content-creator/models/tag_model.dart';
import 'package:smacredit/src/content-creator/models/upload_response.dart';
import 'package:smacredit/src/content-creator/widgets/success_dialog.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/widgets/CustomOverlay.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path/path.dart' as p;
import 'package:smacredit/src/brand/app_brand.dart';

// ─── Data Models ─────────────────────────────────────────────────────────────

class _TextLayer {
  String text;
  Color color;
  double fontSize;
  Offset position; // fractional [0,1] of the preview area

  _TextLayer({
    required this.text,
    required this.color,
    required this.fontSize,
    required this.position,
  });
}

class _PaintStroke {
  final List<Offset> points;
  final Color color;
  final double width;

  _PaintStroke({
    required this.points,
    required this.color,
    required this.width,
  });
}

class _EmojiLayer {
  String emoji;
  double size;
  Offset position; // fractional [0,1]

  _EmojiLayer({
    required this.emoji,
    required this.size,
    required this.position,
  });
}

class _VideoFilter {
  final String name;
  final List<double>? matrix; // null = original (identity)
  const _VideoFilter(this.name, this.matrix);
}

const List<_VideoFilter> _kFilters = [
  _VideoFilter('Original', null),
  _VideoFilter('Warm', [
    1.15, 0.0, 0.0, 0.0, 10.0,
    0.0, 1.0, 0.0, 0.0, 5.0,
    0.0, 0.0, 0.85, 0.0, -10.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ]),
  _VideoFilter('Cool', [
    0.85, 0.0, 0.0, 0.0, -5.0,
    0.0, 0.98, 0.0, 0.0, 0.0,
    0.0, 0.0, 1.2, 0.0, 15.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ]),
  _VideoFilter('B&W', [
    0.299, 0.587, 0.114, 0.0, 0.0,
    0.299, 0.587, 0.114, 0.0, 0.0,
    0.299, 0.587, 0.114, 0.0, 0.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ]),
  _VideoFilter('Fade', [
    0.85, 0.0, 0.0, 0.0, 25.0,
    0.0, 0.85, 0.0, 0.0, 25.0,
    0.0, 0.0, 0.85, 0.0, 25.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ]),
  _VideoFilter('Drama', [
    1.4, -0.1, -0.1, 0.0, -20.0,
    -0.1, 1.4, -0.1, 0.0, -20.0,
    -0.1, -0.1, 1.4, 0.0, -20.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ]),
  _VideoFilter('Sepia', [
    0.393, 0.769, 0.189, 0.0, 0.0,
    0.349, 0.686, 0.168, 0.0, 0.0,
    0.272, 0.534, 0.131, 0.0, 0.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ]),
  _VideoFilter('Vivid', [
    1.4, -0.2, -0.2, 0.0, 0.0,
    -0.2, 1.4, -0.2, 0.0, 0.0,
    -0.2, -0.2, 1.4, 0.0, 0.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ]),
];


const Map<String, List<String>> _kEmoji = {
  'Smileys': ['😀','😂','😍','🥰','😎','🤔','😢','😡','🤣','😊','😇','🥺','🤩','😏','🤗','😴','😬','🤪','🥳','😤'],
  'Hands':   ['👋','✌️','🤞','👍','👎','👏','🙌','✊','🤙','💅','🖐','👌','🤘','🤜','🤛','👊','🫶','🫰','🤟','☝️'],
  'Hearts':  ['❤️','🧡','💛','💚','💙','💜','🖤','🤍','💗','💓','💖','💕','💞','💝','❣️','💔','🩷','🩶','🩵','♥️'],
  'Nature':  ['🌟','🌈','🌸','🌺','🍀','🌙','⭐','☀️','🌊','🦋','🌻','🍁','🌴','🌵','🔥','❄️','🌪️','🌈','🌿','🍃'],
  'Fun':     ['💯','🎉','🎊','✨','💥','🏆','👑','💎','🚀','🎵','🎶','🎤','🎸','🎯','🎲','🎮','🧨','🎁','🪄','💫'],
};

final List<Color> _kTextColors = [
  Colors.white,
  Colors.black,
  AppBrand.primary,
  Color(0xFFFFD700),
  Color(0xFFFF4B2B),
  Color(0xFF4FC3F7),
  Color(0xFFCE93D8),
  Color(0xFFFF80AB),
];

// ─── Main Screen ─────────────────────────────────────────────────────────────

class AddShortVideoScreen extends StatefulWidget {
  final Playlist playlist;
  final File? initialVideoFile;
  const AddShortVideoScreen({
    super.key,
    required this.playlist,
    this.initialVideoFile,
  });

  @override
  StateMVC<AddShortVideoScreen> createState() => _AddShortVideoScreenState();
}

class _AddShortVideoScreenState extends StateMVC<AddShortVideoScreen> {
  final _formKey = GlobalKey<FormState>();
  late CreatorController _con;

  _AddShortVideoScreenState() : super(CreatorController()) {
    _con = controller as CreatorController;
  }

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  File? _rawVideoFile;
  File? _editedVideoFile;
  String _accessType = 'free';
  String _visibility = 'NOT_VISIBLE';
  ContentRating? _contentRating;
  String _selectedCurrency = 'USD';
  final List<TagModel> _selectedTags = [];
  File? _thumbNail;
  String? _loadingText;
  final ImagePicker _picker = ImagePicker();

  static const Duration _maxShortDuration = Duration(minutes: 3);

  @override
  void initState() {
    super.initState();
    _con.listenForContentRatings();
    _con.listenForTags();
    if (widget.initialVideoFile != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handlePickedFile(XFile(widget.initialVideoFile!.path));
      });
    }
  }

  void _showSourcePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(ctx).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Add Short Video',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppBrand.primary.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.videocam_rounded,
                      color: AppBrand.primary),
                ),
                title: const Text('Record with Camera',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Record up to 3 minutes'),
                onTap: () {
                  Navigator.pop(ctx);
                  _recordVideo();
                },
              ),
              ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppBrand.primary.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.photo_library_rounded,
                      color: AppBrand.primary),
                ),
                title: const Text('Choose from Gallery',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Select an existing video'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickVideo();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _recordVideo() async {
    final XFile? filex = await _picker.pickVideo(
      source: ImageSource.camera,
      maxDuration: _maxShortDuration,
    );
    if (filex == null || !mounted) return;
    await _handlePickedFile(filex);
  }

  Future<void> _pickVideo() async {
    final XFile? filex = await _picker.pickVideo(source: ImageSource.gallery);
    if (filex == null || !mounted) return;
    await _handlePickedFile(filex);
  }

  Future<void> _handlePickedFile(XFile filex, {int initialFilterIndex = 0}) async {
    setState(() {
      _loadingText = 'Loading video…';
      _con.loading = true;
    });
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final newPath = p.join(appDir.path, p.basename(filex.path));
      final File video;
      if (filex.path == newPath) {
        video = File(filex.path);
      } else {
        video = await File(filex.path).copy(newPath);
      }

      final vpc = VideoPlayerController.file(video);
      try {
        await vpc.initialize();
      } catch (e) {
        await vpc.dispose();
        debugPrint('Video init error: $e');
        if (mounted) {
          setState(() { _con.loading = false; _loadingText = null; });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not read this video. Please try a different file.')),
          );
        }
        return;
      }
      final duration = vpc.value.duration;
      await vpc.dispose();

      if (!mounted) return;
      setState(() {
        _rawVideoFile = video;
        _editedVideoFile = null;
        _thumbNail = null;
        _con.loading = false;
        _loadingText = null;
      });

      await _openEditor(video, duration, initialFilterIndex: initialFilterIndex);
    } catch (e) {
      debugPrint('Handle file error: $e');
      if (mounted) {
        setState(() { _con.loading = false; _loadingText = null; });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _openEditor(File video, Duration duration, {int initialFilterIndex = 0}) async {
    final File? result = await Navigator.push<File>(
      context,
      MaterialPageRoute(
        builder: (_) => _ShortVideoEditorPage(
          videoFile: video,
          videoDuration: duration,
          maxDuration: _maxShortDuration,
          initialFilterIndex: initialFilterIndex,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() => _loadingText = 'Generating thumbnail…');
      final String? thumbPath = await _generateThumbnail(result);
      setState(() {
        _editedVideoFile = result;
        _thumbNail = thumbPath != null ? File(thumbPath) : null;
        _loadingText = null;
      });
      if (thumbPath != null) _con.uploadVideoThumb(File(thumbPath));
    }
  }

  Future<String?> _generateThumbnail(File videoFile) async {
    try {
      final tempDir = await getTemporaryDirectory();
      return await VideoThumbnail.thumbnailFile(
        video: videoFile.path,
        thumbnailPath: tempDir.path,
        imageFormat: ImageFormat.JPEG,
        maxHeight: 200,
        quality: 75,
        timeMs: 1000,
      );
    } catch (e) {
      debugPrint('Thumbnail error: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CustomOverlay(
      loading: _con.loading,
      text: _loadingText,
      child: Scaffold(
        backgroundColor: isDark ? Colors.black : const Color(0xFFF9F9F9),
        appBar: AppBar(
          backgroundColor: isDark ? Colors.black : Colors.white,
          elevation: 0.5,
          leading: IconButton(
            icon: Icon(Icons.close,
                color: isDark ? Colors.white : Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Add Short Video',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          bottom: _con.uploadingVideo ? _buildUploadProgress() : null,
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              const _UploadInfoCard(),
              _buildVideoPickerArea(isDark),
              if (_editedVideoFile != null) _buildEditAgainButton(isDark),
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('Content Details'),
                      _buildTextField('Short Video Title', _titleController,
                          Icons.movie_outlined, isDark),
                      const SizedBox(height: 16),
                      _buildTextField('Description', _descController,
                          Icons.description_outlined, isDark,
                          maxLines: 3),
                      const SizedBox(height: 24),
                      _buildSectionTitle('Content Rating'),
                      _buildContentRatingDropdown(isDark),
                      const SizedBox(height: 24),
                      _buildSectionTitle('Visibility'),
                      _buildDropdownField(
                        'Release',
                        _visibility,
                        ['NOT_VISIBLE', 'VISIBLE'],
                        (val) => setState(() => _visibility = val!),
                        isDark,
                        icon: Icons.visibility_outlined,
                      ),
                      const SizedBox(height: 24),
                      if (widget.playlist.type != 'paid') ...[
                        _buildSectionTitle('Monetization'),
                        _buildDropdownField(
                          'Access',
                          _accessType,
                          ['free', 'paid'],
                          (val) => setState(() => _accessType = val!),
                          isDark,
                          icon: Icons.lock_open,
                        ),
                      ],
                      if (_accessType == 'paid' && widget.playlist.type != 'paid') ...[
                        const SizedBox(height: 16),
                        Row(children: [
                          Expanded(
                            child: _buildTextField('Price', _priceController,
                                Icons.payments_outlined, isDark,
                                isNumber: true),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildDropdownField(
                              'Currency',
                              _selectedCurrency,
                              ['USD', 'EUR', 'GBP'],
                              (val) =>
                                  setState(() => _selectedCurrency = val!),
                              isDark,
                            ),
                          ),
                        ]),
                      ],
                      const SizedBox(height: 24),
                      _buildSectionTitle('Tags'),
                      _buildTagsSection(isDark),
                      const SizedBox(height: 40),
                      _buildPostButton(),
                      const SizedBox(height: 50),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSize _buildUploadProgress() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(6),
      child: _con.uploadProgress > 0 && _con.uploadProgress < 1
          ? LinearProgressIndicator(
              value: _con.uploadProgress,
              minHeight: 6,
              color: AppBrand.primary,
              backgroundColor: Colors.grey.shade200,
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildVideoPickerArea(bool isDark) {
    return GestureDetector(
      onTap: _showSourcePicker,
      child: Container(
        width: double.infinity,
        height: 220,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isDark ? Colors.white10 : Colors.grey.shade200),
        ),
        child: _editedVideoFile != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(fit: StackFit.expand, children: [
                  if (_thumbNail != null)
                    Image.file(_thumbNail!, fit: BoxFit.cover),
                  Container(color: Colors.black26),
                  Center(
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      child:
                          Icon(Icons.play_arrow, color: AppBrand.primary),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('SHORT',
                          style: TextStyle(
                              color: AppBrand.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1)),
                    ),
                  ),
                ]),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.video_call_rounded,
                      size: 50, color: AppBrand.primary),
                  const SizedBox(height: 12),
                  Text('Select Short Video',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black)),
                  const Text('MP4, MOV · Max 60 seconds',
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
      ),
    );
  }

  Widget _buildEditAgainButton(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: OutlinedButton.icon(
        onPressed: () async {
          if (_rawVideoFile == null) return;
          final vpc = VideoPlayerController.file(_rawVideoFile!);
          await vpc.initialize();
          final duration = vpc.value.duration;
          await vpc.dispose();
          if (context.mounted) await _openEditor(_rawVideoFile!, duration);
        },
        icon: Icon(Icons.edit, color: AppBrand.primary),
        label: Text('Edit Again',
            style: TextStyle(color: AppBrand.primary)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppBrand.primary),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          minimumSize: const Size(double.infinity, 44),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title.toUpperCase(),
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 1.2)),
      );

  Widget _buildTextField(String label, TextEditingController controller,
      IconData icon, bool isDark,
      {int maxLines = 1, bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: AppBrand.primary),
        filled: true,
        fillColor: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
      ),
    );
  }

  Widget _buildDropdownField(String label, String value, List<String> items,
      Function(String?) onChanged, bool isDark,
      {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(children: [
        if (icon != null)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Icon(icon, size: 20, color: AppBrand.primary),
          ),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
              items: items
                  .map((e) => DropdownMenuItem(
                        value: e,
                        child: Text(e.toUpperCase(),
                            style: TextStyle(
                                color:
                                    isDark ? Colors.white : Colors.black,
                                fontSize: 13,
                                fontWeight: FontWeight.bold)),
                      ))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildContentRatingDropdown(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(children: [
        Padding(
          padding: EdgeInsets.only(right: 10),
          child: Icon(Icons.subtitles_outlined,
              size: 20, color: AppBrand.primary),
        ),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<ContentRating>(
              value: _contentRating,
              isExpanded: true,
              hint: const Text('Select Rating'),
              dropdownColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
              items: _con.contentRatings
                  .map((e) => DropdownMenuItem(
                        value: e,
                        child: Text((e.name ?? '').toUpperCase(),
                            style: TextStyle(
                                color:
                                    isDark ? Colors.white : Colors.black,
                                fontSize: 13,
                                fontWeight: FontWeight.bold)),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _contentRating = v),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildTagsSection(bool isDark) {
    if (_con.tags.isEmpty) {
      return const Text('No tags available',
          style: TextStyle(color: Colors.grey, fontSize: 13));
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _con.tags.map((tag) {
        final isSelected = _selectedTags.any((t) => t.id == tag.id);
        return FilterChip(
          label: Text(tag.name),
          selected: isSelected,
          onSelected: (sel) {
            setState(() {
              if (sel) {
                _selectedTags.add(tag);
              } else {
                _selectedTags.removeWhere((t) => t.id == tag.id);
              }
            });
          },
          selectedColor: AppBrand.primary.withOpacity(0.2),
          checkmarkColor: AppBrand.primary,
          labelStyle: TextStyle(
            color: isSelected
                ? AppBrand.primary
                : (isDark ? Colors.white70 : Colors.black87),
            fontWeight:
                isSelected ? FontWeight.bold : FontWeight.normal,
          ),
          backgroundColor:
              isDark ? Colors.white.withOpacity(0.05) : Colors.white,
          side: BorderSide(
              color: isSelected
                  ? AppBrand.primary
                  : Colors.grey.shade300),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8)),
        );
      }).toList(),
    );
  }

  Widget _buildPostButton() {
    final bool canPost = _editedVideoFile != null &&
        _con.videoThumb != null &&
        _contentRating != null;
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        gradient: canPost
            ? LinearGradient(
                colors: [AppBrand.primary, Color(0xFFBCCB4F)])
            : null,
        color: canPost ? null : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ElevatedButton(
        onPressed: canPost ? _handlePost : null,
        style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent),
        child: const Text('POST SHORT VIDEO',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16)),
      ),
    );
  }

  Future<void> _handlePost() async {
    if (!_formKey.currentState!.validate()) return;

    final file = _editedVideoFile!;
    final String resolution = await _getVideoResolution(file);
    final int durationInSeconds = await _getVideoDuration(file);
    final int size = await file.length();

    final Map map = {
      'title': _titleController.text,
      'playlist_id': widget.playlist.id,
      'channel_id': widget.playlist.channelId,
      'description': _descController.text,
      'content_rating_id': _contentRating?.id,
      'access_type': _accessType,
      'visibility': _visibility,
      'price': _priceController.text.isEmpty ? 0 : _priceController.text,
      'currency': _selectedCurrency,
      'source_file_url': _con.video?.fileLink,
      'thumbnail_url': _con.videoThumb?.fileLink,
      'duration_seconds': durationInSeconds,
      'file_size_bytes': size,
      'resolution_max': resolution,
      'is_audio': false,
      'is_short': true,
      'extension': file.path.split('.').last,
      'tag_ids': _selectedTags.map((t) => t.id).toList(),
    };

    final S3UploadResponse? res =
        await _con.createVideoWithoutFile(map, file);
    if (!context.mounted) return;
    if (res != null) {
      _showSuccess(context);
    } else {
      CustomMessageHandler()
          .showErrorSnakeBar(context, 'Upload failed. Please try again.');
    }
  }

  Future<String> _getVideoResolution(File videoFile) async {
    final controller = VideoPlayerController.file(videoFile);
    try {
      await controller.initialize();
      final double h = controller.value.size.height;
      await controller.dispose();
      if (h >= 2160) return '4K';
      if (h >= 1080) return '1080p';
      if (h >= 720) return '720p';
      return '${h.toInt()}p';
    } catch (_) {
      return 'Unknown';
    }
  }

  Future<int> _getVideoDuration(File videoFile) async {
    final controller = VideoPlayerController.file(videoFile);
    try {
      await controller.initialize();
      final int d = controller.value.duration.inSeconds;
      await controller.dispose();
      return d;
    } catch (_) {
      return 0;
    }
  }

  void _showSuccess(BuildContext dialogContext) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => SuccessDialog(
        message:
            "Your short video has been added! Check 'Uploads' for progress. You will be notified when processing is complete.",
        onDismiss: () {
          Navigator.of(dialogContext).pop();
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

// ─── Editor Page ─────────────────────────────────────────────────────────────

class _ShortVideoEditorPage extends StatefulWidget {
  final File videoFile;
  final Duration videoDuration;
  final Duration maxDuration;
  final int initialFilterIndex;

  const _ShortVideoEditorPage({
    required this.videoFile,
    required this.videoDuration,
    required this.maxDuration,
    this.initialFilterIndex = 0,
  });

  @override
  State<_ShortVideoEditorPage> createState() => _ShortVideoEditorPageState();
}

class _ShortVideoEditorPageState extends State<_ShortVideoEditorPage> {
  // ── Player ──────────────────────────────────────────────────────────────────
  late VideoPlayerController _player;
  bool _playerReady = false;
  Uint8List? _previewThumbnail;
  List<Uint8List> _frameThumbs = [];
  bool _loadingFrames = false;
  bool _muted = false;
  bool _isPlaying = true;
  bool _showPlayIcon = false;

  // ── Music track ─────────────────────────────────────────────────────────────
  File? _musicFile;
  String? _musicName;
  double _musicVolume = 1.0;
  Duration _musicDuration = Duration.zero;
  Duration _musicStart = Duration.zero;
  Duration _musicEnd = Duration.zero;
  AudioPlayer? _audioPreviewPlayer;
  bool _audioPreviewPlaying = false;

  // ── Render ──────────────────────────────────────────────────────────────────
  bool _isRendering = false;
  double _renderProgress = 0;
  StreamSubscription<pve.ProgressModel>? _progressSub;
  final GlobalKey _overlayKey = GlobalKey();

  // ── Tabs: 0=Trim 1=Filters 2=Text 3=Paint 4=Emoji ──────────────────────────
  int _activeTab = 0;

  // ── Trim ─────────────────────────────────────────────────────────────────────
  late Duration _trimStart;
  late Duration _trimEnd;

  // ── Filters ──────────────────────────────────────────────────────────────────
  int _selectedFilter = 0;

  // ── Text layers ──────────────────────────────────────────────────────────────
  final List<_TextLayer> _textLayers = [];
  int? _selectedTextIndex;

  // ── Paint ────────────────────────────────────────────────────────────────────
  final List<_PaintStroke> _strokes = [];
  _PaintStroke? _currentStroke;
  Color _paintColor = const Color(0xFFFF4B2B);
  double _strokeWidth = 6.0;

  // ── Emoji layers ─────────────────────────────────────────────────────────────
  final List<_EmojiLayer> _emojiLayers = [];
  int? _selectedEmojiIndex;
  String _emojiCategory = 'Smileys';

  @override
  void initState() {
    super.initState();
    _trimStart = Duration.zero;
    _trimEnd = _clamp(widget.videoDuration);
    _selectedFilter = widget.initialFilterIndex.clamp(0, _kFilters.length - 1);
    _initPlayer();
  }

  Duration _clamp(Duration d) =>
      d > widget.maxDuration ? widget.maxDuration : d;

  Future<void> _initPlayer() async {
    _player = VideoPlayerController.file(widget.videoFile);
    try {
      await _player.initialize();
    } catch (e) {
      debugPrint('Editor player init error: $e');
      await _player.dispose();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open video in editor. Please try again.')),
        );
        Navigator.pop(context);
      }
      return;
    }
    _player.setLooping(true);
    _player.play();
    _player.addListener(() {
      if (mounted) setState(() => _isPlaying = _player.value.isPlaying);
    });
    if (mounted) setState(() => _playerReady = true);
    _loadPreviewThumbnail();
    _loadFrameThumbs();
  }

  void _togglePlayPause() {
    if (_player.value.isPlaying) {
      _player.pause();
    } else {
      _player.play();
    }
    setState(() {
      _isPlaying = !_isPlaying;
      _showPlayIcon = true;
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _showPlayIcon = false);
    });
  }

  Future<void> _loadPreviewThumbnail() async {
    try {
      final bytes = await VideoThumbnail.thumbnailData(
        video: widget.videoFile.path,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 60,
        quality: 50,
      );
      if (mounted && bytes != null) {
        setState(() => _previewThumbnail = bytes);
      }
    } catch (_) {}
  }

  Future<void> _loadFrameThumbs() async {
    if (_loadingFrames) return;
    setState(() => _loadingFrames = true);
    final totalMs = widget.videoDuration.inMilliseconds;
    final int count = (widget.videoDuration.inSeconds / 3).ceil().clamp(8, 20);
    final List<Uint8List> frames = [];
    for (int i = 0; i < count; i++) {
      final timeMs = count == 1 ? 0 : (totalMs * i ~/ (count - 1));
      try {
        final bytes = await VideoThumbnail.thumbnailData(
          video: widget.videoFile.path,
          imageFormat: ImageFormat.JPEG,
          timeMs: timeMs,
          maxWidth: 80,
          quality: 40,
        );
        if (bytes != null) frames.add(bytes);
      } catch (_) {}
    }
    if (mounted) setState(() { _frameThumbs = frames; _loadingFrames = false; });
  }

  @override
  void dispose() {
    _player.dispose();
    _progressSub?.cancel();
    _audioPreviewPlayer?.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _fmtAudio(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ── Rendering ────────────────────────────────────────────────────────────────

  Future<Uint8List?> _renderTextOverlay() async {
    try {
      final boundary = _overlayKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(
          pixelRatio: ui.PlatformDispatcher.instance.views.first.devicePixelRatio);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Overlay render error: $e');
      return null;
    }
  }

  Future<void> _applyAndRender() async {
    setState(() {
      _isRendering = true;
      _renderProgress = 0;
    });
    _player.pause();

    _progressSub =
        pve.ProVideoEditor.instance.progressStream.listen((event) {
      if (mounted) setState(() => _renderProgress = event.progress);
    });

    try {
      final tempDir = await getTemporaryDirectory();
      final outPath = p.join(tempDir.path,
          'short_${DateTime.now().millisecondsSinceEpoch}.mp4');

      Uint8List? overlayBytes;
      final bool hasOverlay = _textLayers.isNotEmpty ||
          _strokes.isNotEmpty ||
          _emojiLayers.isNotEmpty;
      if (hasOverlay) {
        overlayBytes = await _renderTextOverlay();
      }

      final renderData = pve.VideoRenderData(
        videoSegments: [
          pve.VideoSegment(
            video: pve.EditorVideo.file(widget.videoFile),
            startTime: _trimStart,
            endTime: _trimEnd,
          ),
        ],
        enableAudio: !_muted,
        audioTracks: _musicFile != null
            ? [
                pve.VideoAudioTrack(
                  path: _musicFile!.path,
                  volume: _musicVolume,
                  loop: true,
                  audioStartTime: _musicStart > Duration.zero ? _musicStart : null,
                  audioEndTime: _musicDuration > Duration.zero && _musicEnd < _musicDuration ? _musicEnd : null,
                )
              ]
            : [],
        colorFilters: _selectedFilter > 0
            ? [pve.ColorFilter(matrix: _kFilters[_selectedFilter].matrix!)]
            : [],
        imageLayers: overlayBytes != null
            ? [
                pve.ImageLayer(
                  image: pve.EditorLayerImage.memory(overlayBytes),
                )
              ]
            : [],
      );

      final String resultPath = await pve.ProVideoEditor.instance
          .renderVideoToFile(outPath, renderData);

      if (!mounted) return;
      final confirmed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => _RenderedVideoPreviewPage(videoFile: File(resultPath)),
        ),
      );
      if (mounted && confirmed == true) {
        Navigator.pop(context, File(resultPath));
      } else if (mounted) {
        _player.play();
        setState(() => _isRendering = false);
      }
    } catch (e) {
      debugPrint('Render error: $e');
      if (mounted) {
        setState(() => _isRendering = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Rendering failed. Please try again.')),
        );
      }
    } finally {
      _progressSub?.cancel();
    }
  }

  // ── Text dialog ──────────────────────────────────────────────────────────────

  Future<void> _showAddTextDialog() async {
    final textController = TextEditingController();
    Color pickedColor = Colors.white;
    double pickedSize = 32.0;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Add Text',
              style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: textController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Enter text…',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Color',
                  style: TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _kTextColors.map((c) {
                  final isSelected = pickedColor == c;
                  return GestureDetector(
                    onTap: () => setS(() => pickedColor = c),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? AppBrand.primary
                              : Colors.white24,
                          width: isSelected ? 2.5 : 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Size',
                      style: TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Text('${pickedSize.toInt()}px',
                      style: TextStyle(
                          color: AppBrand.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              Slider(
                value: pickedSize,
                min: 16,
                max: 72,
                activeColor: AppBrand.primary,
                inactiveColor: Colors.white24,
                onChanged: (v) => setS(() => pickedSize = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54)),
            ),
            TextButton(
              onPressed: () {
                if (textController.text.trim().isNotEmpty) {
                  setState(() {
                    _textLayers.add(_TextLayer(
                      text: textController.text.trim(),
                      color: pickedColor,
                      fontSize: pickedSize,
                      position: const Offset(0.1, 0.4),
                    ));
                    _selectedTextIndex = _textLayers.length - 1;
                  });
                }
                Navigator.pop(ctx);
              },
              child: Text('Add',
                  style: TextStyle(
                      color: AppBrand.primary,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final totalMs = widget.videoDuration.inMilliseconds.toDouble();
    final sliderMax = totalMs;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed:
              _isRendering ? null : () => Navigator.pop(context),
        ),
        title: const Text('Edit Short Video',
            style: TextStyle(color: Colors.white, fontSize: 17)),
        actions: [
          if (!_isRendering)
            TextButton(
              onPressed: _applyAndRender,
              child: Text('APPLY',
                  style: TextStyle(
                      color: AppBrand.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
            ),
        ],
      ),
      body: GestureDetector(
        onTap: () => setState(() {
          _selectedTextIndex = null;
          _selectedEmojiIndex = null;
        }),
        child: Column(
          children: [
            Expanded(child: _buildVideoArea()),
            if (!_isRendering) _buildTabBar(),
            if (_isRendering)
              _buildRenderProgressPanel()
            else if (_activeTab == 0)
              _buildTrimPanel(sliderMax)
            else if (_activeTab == 1)
              _buildFiltersPanel()
            else if (_activeTab == 2)
              _buildTextPanel()
            else if (_activeTab == 3)
              _buildPaintPanel()
            else if (_activeTab == 4)
              _buildEmojiPanel()
            else
              _buildMusicPanel(),
          ],
        ),
      ),
    );
  }

  // ── Video preview ─────────────────────────────────────────────────────────────

  Widget _buildVideoArea() {
    if (!_playerReady) {
      return Center(
          child: CircularProgressIndicator(color: AppBrand.primary));
    }

    final aspectRatio = _player.value.aspectRatio;

    return LayoutBuilder(builder: (ctx, constraints) {
      double w = constraints.maxWidth;
      double h = w / aspectRatio;
      if (h > constraints.maxHeight) {
        h = constraints.maxHeight;
        w = h * aspectRatio;
      }

      return Center(
        child: SizedBox(
          width: w,
          height: h,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Video (filtered) ──
              GestureDetector(
                onTap: _togglePlayPause,
                child: _selectedFilter == 0
                    ? VideoPlayer(_player)
                    : ColorFiltered(
                        colorFilter: ColorFilter.matrix(
                            _kFilters[_selectedFilter].matrix!),
                        child: VideoPlayer(_player),
                      ),
              ),

              // ── Play/pause flash icon ──
              if (_showPlayIcon || !_isPlaying)
                Center(
                  child: AnimatedOpacity(
                    opacity: _showPlayIcon || !_isPlaying ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: Colors.black45,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ),

              // ── All overlays: paint + text + emoji (captured for rendering) ──
              RepaintBoundary(
                key: _overlayKey,
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    children: [
                      // Paint strokes
                      CustomPaint(
                        size: Size(w, h),
                        painter: _VideoPainter(_strokes, _currentStroke),
                      ),
                      // Text layers
                      ..._textLayers.map((layer) => Positioned(
                            left: layer.position.dx * w,
                            top: layer.position.dy * h,
                            child: _buildTextLabel(layer),
                          )),
                      // Emoji layers
                      ..._emojiLayers.map((layer) => Positioned(
                            left: layer.position.dx * w,
                            top: layer.position.dy * h,
                            child: Text(layer.emoji,
                                style: TextStyle(fontSize: layer.size)),
                          )),
                    ],
                  ),
                ),
              ),

              // ── Paint drawing layer (tab 3 only, NOT in RepaintBoundary) ──
              if (_activeTab == 3)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (d) => setState(() {
                      _currentStroke = _PaintStroke(
                        points: [d.localPosition],
                        color: _paintColor,
                        width: _strokeWidth,
                      );
                    }),
                    onPanUpdate: (d) {
                      if (_currentStroke == null) return;
                      setState(
                          () => _currentStroke!.points.add(d.localPosition));
                    },
                    onPanEnd: (_) => setState(() {
                      if (_currentStroke != null) {
                        _strokes.add(_currentStroke!);
                        _currentStroke = null;
                      }
                    }),
                  ),
                ),

              // ── Text interactive handles (tab 2, NOT captured) ──
              if (_activeTab == 2 && _textLayers.isNotEmpty)
                Positioned.fill(
                  child: Stack(
                    children: _textLayers.asMap().entries.map((e) {
                      final i = e.key;
                      final layer = e.value;
                      final sel = _selectedTextIndex == i;
                      return Positioned(
                        left: layer.position.dx * w,
                        top: layer.position.dy * h,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _selectedTextIndex = i),
                          onPanUpdate: (d) => setState(() {
                            layer.position = Offset(
                              (layer.position.dx + d.delta.dx / w)
                                  .clamp(0.0, 0.9),
                              (layer.position.dy + d.delta.dy / h)
                                  .clamp(0.0, 0.9),
                            );
                          }),
                          child: _layerHandle(
                            child: _buildTextLabel(layer),
                            selected: sel,
                            onDelete: () => setState(() {
                              _textLayers.removeAt(i);
                              _selectedTextIndex = null;
                            }),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

              // ── Emoji interactive handles (tab 4, NOT captured) ──
              if (_activeTab == 4 && _emojiLayers.isNotEmpty)
                Positioned.fill(
                  child: Stack(
                    children: _emojiLayers.asMap().entries.map((e) {
                      final i = e.key;
                      final layer = e.value;
                      final sel = _selectedEmojiIndex == i;
                      return Positioned(
                        left: layer.position.dx * w,
                        top: layer.position.dy * h,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _selectedEmojiIndex = i),
                          onPanUpdate: (d) => setState(() {
                            layer.position = Offset(
                              (layer.position.dx + d.delta.dx / w)
                                  .clamp(0.0, 0.9),
                              (layer.position.dy + d.delta.dy / h)
                                  .clamp(0.0, 0.9),
                            );
                          }),
                          child: _layerHandle(
                            child: Text(layer.emoji,
                                style: TextStyle(fontSize: layer.size)),
                            selected: sel,
                            onDelete: () => setState(() {
                              _emojiLayers.removeAt(i);
                              _selectedEmojiIndex = null;
                            }),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

              // ── Mute toggle button ──
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () {
                    setState(() => _muted = !_muted);
                    _player.setVolume(_muted ? 0 : 1);
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _muted ? Icons.volume_off : Icons.volume_up,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _layerHandle({
    required Widget child,
    required bool selected,
    required VoidCallback onDelete,
  }) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: selected
          ? BoxDecoration(
              border: Border.all(color: AppBrand.primary, width: 1.5),
              borderRadius: BorderRadius.circular(6),
            )
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          child,
          if (selected) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: onDelete,
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF4B2B),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 12, color: Colors.white),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTextLabel(_TextLayer layer) {
    return Text(
      layer.text,
      style: TextStyle(
        color: layer.color,
        fontSize: layer.fontSize,
        fontWeight: FontWeight.bold,
        fontFamily: 'Poppins',
        shadows: const [
          Shadow(
              color: Colors.black54, blurRadius: 6, offset: Offset(1, 1)),
        ],
      ),
    );
  }

  // ── Tab bar ───────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Container(
      color: const Color(0xFF111111),
      child: Row(
        children: [
          _buildTab(0, Icons.content_cut, 'Trim'),
          _buildTab(1, Icons.auto_fix_high, 'Filter'),
          _buildTab(2, Icons.text_fields, 'Text'),
          _buildTab(3, Icons.brush, 'Paint'),
          _buildTab(4, Icons.tag_faces, 'Emoji'),
          // _buildTab(5, Icons.music_note, 'Music'),
        ],
      ),
    );
  }

  Widget _buildTab(int index, IconData icon, String label) {
    final isActive = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _activeTab = index;
          _selectedTextIndex = null;
          _selectedEmojiIndex = null;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isActive
                    ? AppBrand.primary
                    : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 20,
                  color: isActive
                      ? AppBrand.primary
                      : Colors.white38),
              const SizedBox(height: 3),
              Text(label,
                  style: TextStyle(
                      fontSize: 10,
                      color: isActive
                          ? AppBrand.primary
                          : Colors.white38,
                      fontWeight: isActive
                          ? FontWeight.bold
                          : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }

  // ── Trim panel ────────────────────────────────────────────────────────────────

  Widget _buildFrameStrip(double totalMs) {
    const double stripHeight = 52;
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: stripHeight,
          child: Stack(children: [
            // Frames row
            if (_frameThumbs.isEmpty)
              Container(
                color: Colors.white10,
                alignment: Alignment.center,
                child: _loadingFrames
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white38))
                    : const Icon(Icons.movie, color: Colors.white24, size: 20),
              )
            else
              Row(
                children: _frameThumbs
                    .map((b) => Expanded(
                          child: Image.memory(b,
                              fit: BoxFit.cover,
                              height: stripHeight,
                              gaplessPlayback: true),
                        ))
                    .toList(),
              ),
            // Dark overlay for unselected left region
            if (totalMs > 0 && _trimStart.inMilliseconds > 0)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: width * (_trimStart.inMilliseconds / totalMs),
                child: Container(color: Colors.black54),
              ),
            // Dark overlay for unselected right region
            if (totalMs > 0 && _trimEnd.inMilliseconds < totalMs)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: width * (1 - _trimEnd.inMilliseconds / totalMs),
                child: Container(color: Colors.black54),
              ),
            // Green selection border
            if (totalMs > 0)
              Positioned(
                left: width * (_trimStart.inMilliseconds / totalMs),
                width: (width * ((_trimEnd.inMilliseconds - _trimStart.inMilliseconds) / totalMs))
                    .clamp(0, width),
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppBrand.primary, width: 2),
                  ),
                ),
              ),
          ]),
        ),
      );
    });
  }

  Widget _buildTrimPanel(double sliderMax) {
    final clipDuration = _trimEnd - _trimStart;
    return Container(
      color: const Color(0xFF111111),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(_fmt(_trimStart),
                style:
                    const TextStyle(color: Colors.white60, fontSize: 13)),
            Text('Clip: ${_fmt(clipDuration)}',
                style: TextStyle(
                    color: AppBrand.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
            Text(_fmt(_trimEnd),
                style:
                    const TextStyle(color: Colors.white60, fontSize: 13)),
          ]),
          const SizedBox(height: 8),
          _buildFrameStrip(sliderMax),
          const SizedBox(height: 4),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: RangeSlider(
            values: RangeValues(
              _trimStart.inMilliseconds.toDouble(),
              _trimEnd.inMilliseconds.toDouble(),
            ),
            min: 0,
            max: sliderMax,
            activeColor: AppBrand.primary,
            inactiveColor: Colors.white24,
            onChanged: (values) {
              final newStart =
                  Duration(milliseconds: values.start.toInt());
              Duration newEnd =
                  Duration(milliseconds: values.end.toInt());
              if (newEnd - newStart > widget.maxDuration) {
                newEnd = newStart + widget.maxDuration;
              }
              setState(() {
                _trimStart = newStart;
                _trimEnd = newEnd;
              });
              _player.seekTo(newStart);
            },
          )),
          Text('Max ${widget.maxDuration.inSeconds}s · Drag handles to trim',
              style:
                  const TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      ),
    );
  }

  // ── Filters panel ─────────────────────────────────────────────────────────────

  Widget _buildFiltersPanel() {
    return Container(
      color: const Color(0xFF111111),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 20),
      height: 130,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _kFilters.length,
        itemBuilder: (ctx, i) {
          final filter = _kFilters[i];
          final isSelected = _selectedFilter == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = i),
            child: Container(
              width: 65,
              margin: const EdgeInsets.only(right: 10),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? AppBrand.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: _buildFilterPreviewTile(filter),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    filter.name,
                    style: TextStyle(
                      color: isSelected
                          ? AppBrand.primary
                          : Colors.white54,
                      fontSize: 10,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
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

  Widget _buildFilterPreviewTile(_VideoFilter filter) {
    final child = _previewThumbnail != null
        ? Image.memory(_previewThumbnail!,
            fit: BoxFit.cover, width: 56, height: 80)
        : Container(
            width: 56,
            height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4FC3F7), AppBrand.primary, Color(0xFFE07B4F)],
              ),
            ),
          );

    if (filter.matrix == null) return child;
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(filter.matrix!),
      child: child,
    );
  }

  // ── Text panel ────────────────────────────────────────────────────────────────

  Widget _buildTextPanel() {
    return Container(
      color: const Color(0xFF111111),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _showAddTextDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Text'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppBrand.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            if (_selectedTextIndex != null) ...[
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: () => setState(() {
                  _textLayers.removeAt(_selectedTextIndex!);
                  _selectedTextIndex = null;
                }),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Delete'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF4B2B),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 16),
                ),
              ),
            ],
          ]),
          if (_textLayers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Tap text on video to select · Drag to reposition',
                style:
                    const TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  // ── Paint panel ───────────────────────────────────────────────────────────────

  Widget _buildPaintPanel() {
    return Container(
      color: const Color(0xFF111111),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Color chips
          Row(children: [
            const Text('Color',
                style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
            const SizedBox(width: 12),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ..._kTextColors.map((c) {
                      final sel = _paintColor == c;
                      return GestureDetector(
                        onTap: () => setState(() => _paintColor = c),
                        child: Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sel
                                  ? AppBrand.primary
                                  : Colors.white24,
                              width: sel ? 2.5 : 1,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          // Stroke width + undo/clear
          Row(children: [
            const Text('Size',
                style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
            Expanded(
              child: Slider(
                value: _strokeWidth,
                min: 2,
                max: 30,
                activeColor: _paintColor,
                inactiveColor: Colors.white24,
                onChanged: (v) => setState(() => _strokeWidth = v),
              ),
            ),
            // Live brush preview
            Container(
              width: _strokeWidth.clamp(8, 30),
              height: _strokeWidth.clamp(8, 30),
              decoration:
                  BoxDecoration(color: _paintColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 12),
            // Undo
            GestureDetector(
              onTap: _strokes.isEmpty
                  ? null
                  : () => setState(() => _strokes.removeLast()),
              child: Icon(Icons.undo,
                  color: _strokes.isEmpty
                      ? Colors.white24
                      : Colors.white70,
                  size: 22),
            ),
            const SizedBox(width: 16),
            // Clear all
            GestureDetector(
              onTap: _strokes.isEmpty
                  ? null
                  : () => setState(() => _strokes.clear()),
              child: Icon(Icons.delete_sweep,
                  color: _strokes.isEmpty
                      ? Colors.white24
                      : const Color(0xFFFF4B2B),
                  size: 22),
            ),
          ]),
        ],
      ),
    );
  }

  // ── Emoji panel ───────────────────────────────────────────────────────────────

  Widget _buildEmojiPanel() {
    final emojis = _kEmoji[_emojiCategory] ?? [];
    return Container(
      color: const Color(0xFF111111),
      height: 190,
      child: Column(
        children: [
          // Category tabs
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              children: _kEmoji.keys.map((cat) {
                final sel = _emojiCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => _emojiCategory = cat),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: sel
                          ? AppBrand.primary
                          : Colors.white12,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(cat,
                        style: TextStyle(
                            color: sel ? Colors.white : Colors.white54,
                            fontSize: 11,
                            fontWeight: sel
                                ? FontWeight.bold
                                : FontWeight.normal)),
                  ),
                );
              }).toList(),
            ),
          ),
          // Emoji grid
          Expanded(
            child: GridView.builder(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              scrollDirection: Axis.horizontal,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: emojis.length,
              itemBuilder: (ctx, i) => GestureDetector(
                onTap: () => setState(() {
                  _emojiLayers.add(_EmojiLayer(
                    emoji: emojis[i],
                    size: 40,
                    position: Offset(
                      0.1 + (i % 5) * 0.05,
                      0.3 + (i % 3) * 0.05,
                    ),
                  ));
                  _selectedEmojiIndex = _emojiLayers.length - 1;
                }),
                child: Center(
                  child: Text(emojis[i],
                      style: const TextStyle(fontSize: 26)),
                ),
              ),
            ),
          ),
          if (_selectedEmojiIndex != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(children: [
                const Text('Size',
                    style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
                Expanded(
                  child: Slider(
                    value: _emojiLayers[_selectedEmojiIndex!].size,
                    min: 20,
                    max: 80,
                    activeColor: AppBrand.primary,
                    inactiveColor: Colors.white24,
                    onChanged: (v) => setState(
                        () => _emojiLayers[_selectedEmojiIndex!].size = v),
                  ),
                ),
              ]),
            ),
        ],
      ),
    );
  }

  // ── Music panel ───────────────────────────────────────────────────────────────

  Future<void> _pickMusic() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result == null || result.files.single.path == null) return;
    final path = result.files.single.path!;

    // Load duration via a temporary AudioPlayer
    Duration trackDuration = Duration.zero;
    try {
      final probe = AudioPlayer();
      trackDuration = await probe.setFilePath(path) ?? Duration.zero;
      await probe.dispose();
    } catch (_) {}

    await _audioPreviewPlayer?.dispose();
    _audioPreviewPlayer = null;

    setState(() {
      _musicFile = File(path);
      _musicName = result.files.single.name;
      _musicDuration = trackDuration;
      _musicStart = Duration.zero;
      _musicEnd = trackDuration;
      _audioPreviewPlaying = false;
    });
  }

  Future<void> _toggleAudioPreview() async {
    if (_musicFile == null) return;
    if (_audioPreviewPlaying) {
      await _audioPreviewPlayer?.pause();
      setState(() => _audioPreviewPlaying = false);
      return;
    }
    _audioPreviewPlayer ??= AudioPlayer();
    try {
      await _audioPreviewPlayer!.setFilePath(_musicFile!.path);
      await _audioPreviewPlayer!.seek(_musicStart);
      _audioPreviewPlayer!.play();
      setState(() => _audioPreviewPlaying = true);
      // Stop preview at the selected end time
      Future.delayed(_musicEnd - _musicStart, () async {
        if (mounted && _audioPreviewPlaying) {
          await _audioPreviewPlayer?.pause();
          if (mounted) setState(() => _audioPreviewPlaying = false);
        }
      });
    } catch (_) {
      setState(() => _audioPreviewPlaying = false);
    }
  }

  Widget _buildMusicPanel() {


    return Container(
      color: const Color(0xFF111111),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_musicFile == null) ...[
            Center(
              child: GestureDetector(
                onTap: _pickMusic,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppBrand.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppBrand.primary.withOpacity(0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.audio_file, color: AppBrand.primary, size: 20),
                      SizedBox(width: 10),
                      Text('Pick a music track',
                          style: TextStyle(
                              color: AppBrand.primary,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text('MP3, AAC, WAV, M4A',
                  style: TextStyle(color: Colors.white38, fontSize: 11)),
            ),
          ] else ...[
            // Track header row
            Row(children: [
              GestureDetector(
                onTap: _toggleAudioPreview,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppBrand.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _audioPreviewPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _musicName ?? 'Unknown track',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () async {
                  await _audioPreviewPlayer?.dispose();
                  setState(() {
                    _musicFile = null;
                    _musicName = null;
                    _audioPreviewPlayer = null;
                    _audioPreviewPlaying = false;
                  });
                },
                child: const Icon(Icons.close, color: Colors.white54, size: 20),
              ),
            ]),

            const SizedBox(height: 14),

            // Clip range selector
            if (_musicDuration > Duration.zero) ...[
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(_fmtAudio(_musicStart),
                    style: const TextStyle(color: Colors.white60, fontSize: 12)),
                Text(
                  'Clip: ${_fmtAudio(_musicEnd - _musicStart)}  /  ${_fmtAudio(_musicDuration)}',
                  style: TextStyle(color: AppBrand.primary, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Text(_fmtAudio(_musicEnd),
                    style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ]),
              const SizedBox(height: 4),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 7),
                ),
                child: RangeSlider(
                  values: RangeValues(
                    _musicStart.inMilliseconds.toDouble(),
                    _musicEnd.inMilliseconds.toDouble(),
                  ),
                  min: 0,
                  max: _musicDuration.inMilliseconds.toDouble(),
                  activeColor: AppBrand.primary,
                  inactiveColor: Colors.white24,
                  onChanged: (v) {
                    setState(() {
                      _musicStart = Duration(milliseconds: v.start.toInt());
                      _musicEnd = Duration(milliseconds: v.end.toInt());
                      _audioPreviewPlaying = false;
                    });
                    _audioPreviewPlayer?.pause();
                  },
                ),
              ),
              const SizedBox(height: 2),
              const Center(
                child: Text('Drag handles to select the portion to use',
                    style: TextStyle(color: Colors.white38, fontSize: 11)),
              ),
              const SizedBox(height: 14),
            ],

            // Volume
            Row(children: [
              const Icon(Icons.volume_down, color: Colors.white54, size: 18),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                  ),
                  child: Slider(
                    value: _musicVolume,
                    min: 0,
                    max: 2,
                    activeColor: AppBrand.primary,
                    inactiveColor: Colors.white24,
                    onChanged: (v) => setState(() => _musicVolume = v),
                  ),
                ),
              ),
              const Icon(Icons.volume_up, color: Colors.white54, size: 18),
            ]),
            Center(
              child: Text(
                'Volume: ${(_musicVolume * 100).round()}%',
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: GestureDetector(
                onTap: _pickMusic,
                child: Text('Change track',
                    style: TextStyle(
                        color: AppBrand.primary,
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                        decorationColor: AppBrand.primary)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Render progress ───────────────────────────────────────────────────────────

  Widget _buildRenderProgressPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
      color: const Color(0xFF111111),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: _renderProgress,
              color: AppBrand.primary,
              backgroundColor: Colors.white12,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Processing… ${(_renderProgress * 100).toStringAsFixed(0)}%',
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ─── Painter ─────────────────────────────────────────────────────────────────

// ignore: must_be_immutable — _ShortVideoEditorPageState ends above

class _VideoPainter extends CustomPainter {
  final List<_PaintStroke> strokes;
  final _PaintStroke? current;

  const _VideoPainter(this.strokes, this.current);

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in [...strokes, if (current != null) current!]) {
      _draw(canvas, stroke);
    }
  }

  void _draw(Canvas canvas, _PaintStroke stroke) {
    if (stroke.points.isEmpty) return;
    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (stroke.points.length == 1) {
      paint.style = PaintingStyle.fill;
      canvas.drawCircle(stroke.points.first, stroke.width / 2, paint);
      return;
    }

    final path = Path()
      ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
    for (int i = 1; i < stroke.points.length - 1; i++) {
      final p1 = stroke.points[i];
      final p2 = stroke.points[i + 1];
      path.quadraticBezierTo(
          p1.dx, p1.dy, (p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
    }
    path.lineTo(stroke.points.last.dx, stroke.points.last.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_VideoPainter old) => true;
}

// ─── Info Card ────────────────────────────────────────────────────────────────

class _UploadInfoCard extends StatelessWidget {
  const _UploadInfoCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppBrand.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppBrand.primary.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppBrand.primary, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Short videos are hidden by default after upload. You must manually make them visible once processing is complete.',
              style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Rendered Video Preview Page ─────────────────────────────────────────────

class _RenderedVideoPreviewPage extends StatefulWidget {
  final File videoFile;
  const _RenderedVideoPreviewPage({required this.videoFile});

  @override
  State<_RenderedVideoPreviewPage> createState() =>
      _RenderedVideoPreviewPageState();
}

class _RenderedVideoPreviewPageState
    extends State<_RenderedVideoPreviewPage> {
  late VideoPlayerController _player;
  bool _ready = false;
  bool _isPlaying = true;
  bool _showIcon = false;

  @override
  void initState() {
    super.initState();
    _player = VideoPlayerController.file(widget.videoFile);
    _player.initialize().then((_) {
      _player.setLooping(true);
      _player.play();
      _player.addListener(() {
        if (mounted) setState(() => _isPlaying = _player.value.isPlaying);
      });
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _togglePlay() {
    _isPlaying ? _player.pause() : _player.play();
    setState(() { _showIcon = true; });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _showIcon = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context, false),
          tooltip: 'Back to edit',
        ),
        title: const Text('Preview', style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: _ready
                ? GestureDetector(
                    onTap: _togglePlay,
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: _player.value.aspectRatio,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            VideoPlayer(_player),
                            if (_showIcon || !_isPlaying)
                              Center(
                                child: AnimatedOpacity(
                                  opacity: _showIcon || !_isPlaying ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Container(
                                    width: 60,
                                    height: 60,
                                    decoration: const BoxDecoration(
                                      color: Colors.black45,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _isPlaying ? Icons.pause : Icons.play_arrow,
                                      color: Colors.white,
                                      size: 34,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                : Center(
                    child: CircularProgressIndicator(
                        color: AppBrand.primary)),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Re-edit'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppBrand.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Use Video',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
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
