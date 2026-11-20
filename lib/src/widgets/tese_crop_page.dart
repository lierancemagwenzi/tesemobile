import 'dart:io';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class TeseCropPage extends StatefulWidget {
  final File imageFile;
  /// Fixed ratio (e.g. 16/9, 1/1). Null = free crop.
  final double? aspectRatio;

  const TeseCropPage({super.key, required this.imageFile, this.aspectRatio});

  @override
  State<TeseCropPage> createState() => _TeseCropPageState();
}

class _TeseCropPageState extends State<TeseCropPage> {
  final _editorKey = GlobalKey<ExtendedImageEditorState>();
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leadingWidth: 80,
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
        ),
        title: const Text(
          'Crop Image',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        actions: [
          _processing
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF00D285),
                    ),
                  ),
                )
              : TextButton(
                  onPressed: _onCrop,
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      color: Color(0xFF00D285),
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
        ],
      ),
      body: ExtendedImage.file(
        widget.imageFile,
        fit: BoxFit.contain,
        mode: ExtendedImageMode.editor,
        extendedImageEditorKey: _editorKey,
        cacheRawData: true,
        initEditorConfigHandler: (_) => EditorConfig(
          maxScale: 8.0,
          cropRectPadding: const EdgeInsets.all(24),
          hitTestSize: 22,
          cropAspectRatio: widget.aspectRatio,
          initCropRectType: InitCropRectType.imageRect,
        ),
      ),
    );
  }

  Future<void> _onCrop() async {
    setState(() => _processing = true);
    try {
      final state = _editorKey.currentState!;
      final Rect? cropRect = state.getCropRect();
      final Uint8List rawData = state.rawImageData;
      final editAction = state.editAction;

      final Uint8List? cropped = await compute(_performCrop, {
        'data': rawData,
        'cropRect': cropRect != null
            ? [cropRect.left, cropRect.top, cropRect.width, cropRect.height]
            : null,
        'rotateDegrees': editAction?.rotateDegrees ?? 0.0,
        'flipY': editAction?.flipY ?? false,
        'needCrop': editAction?.needCrop ?? false,
      });

      if (cropped == null || !mounted) return;
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/crop_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await file.writeAsBytes(cropped);
      if (mounted) Navigator.pop(context, file);
    } catch (e, st) {
      debugPrint('TeseCropPage error: $e\n$st');
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }
}

// Top-level so it can run in a compute isolate
Uint8List? _performCrop(Map<String, dynamic> params) {
  final Uint8List rawData = params['data'] as Uint8List;
  final List<dynamic>? rectList = params['cropRect'] as List<dynamic>?;
  final double rotateDegrees = params['rotateDegrees'] as double;
  final bool flipY = params['flipY'] as bool;
  final bool needCrop = params['needCrop'] as bool;

  img.Image? image = img.decodeImage(rawData);
  if (image == null) return null;

  image = img.bakeOrientation(image);

  if (rotateDegrees != 0) {
    image = img.copyRotate(image, angle: rotateDegrees);
  }
  if (flipY) {
    image = img.flip(image, direction: img.FlipDirection.horizontal);
  }
  if (needCrop && rectList != null) {
    image = img.copyCrop(
      image,
      x: (rectList[0] as double).toInt(),
      y: (rectList[1] as double).toInt(),
      width: (rectList[2] as double).toInt(),
      height: (rectList[3] as double).toInt(),
    );
  }

  return Uint8List.fromList(img.encodeJpg(image));
}
