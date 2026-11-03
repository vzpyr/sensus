import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

class VideoThumbnailCache {
  static final Map<String, Uint8List> _memoryThumbnails = {};
  static final Map<String, double> _aspectRatios = {};

  static Uint8List? getThumbnail(String blobId) => _memoryThumbnails[blobId];
  static double? getAspectRatio(String blobId) => _aspectRatios[blobId];

  static void set(String blobId, Uint8List thumbnail, double aspectRatio) {
    _memoryThumbnails[blobId] = thumbnail;
    _aspectRatios[blobId] = aspectRatio;
  }
}

Future<File> _getThumbnailFile(String blobId) async {
  try {
    final supportDir = await getApplicationSupportDirectory();
    final thumbDir = Directory('${supportDir.path}/thumbnails');
    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }
    return File('${thumbDir.path}/thumb_$blobId.jpg');
  } catch (_) {
    final tempDir = await getTemporaryDirectory();
    return File('${tempDir.path}/thumb_$blobId.jpg');
  }
}

Future<String> prepareVideoFilePath({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async {
  final tempDir = await getTemporaryDirectory();
  String sanitized = (name != null && name.isNotEmpty)
      ? name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
      : 'video.mp4';
  if (!sanitized.contains('.')) {
    sanitized = '$sanitized.mp4';
  }
  final file = File('${tempDir.path}/video_${blobId}_$sanitized');
  if (!await file.exists() || await file.length() != bytes.length) {
    await file.writeAsBytes(bytes, flush: true);
  }
  return file.path;
}

Future<VideoPlayerController> createPlatformVideoController({
  required String blobId,
  required Uint8List bytes,
  String? name,
  String? mimeType,
}) async {
  final path = await prepareVideoFilePath(
    blobId: blobId,
    bytes: bytes,
    name: name,
  );
  return VideoPlayerController.file(
    File(path),
    videoPlayerOptions: VideoPlayerOptions(
      mixWithOthers: true,
      allowBackgroundPlayback: false,
    ),
  );
}

Future<Uint8List?> loadPlatformVideoThumbnail(String blobId) async {
  final cached = VideoThumbnailCache.getThumbnail(blobId);
  if (cached != null) return cached;

  try {
    final file = await _getThumbnailFile(blobId);
    if (await file.exists()) {
      final thumbBytes = await file.readAsBytes();
      if (thumbBytes.isNotEmpty) {
        double ratio = 16 / 9;
        try {
          final codec = await ui.instantiateImageCodec(thumbBytes);
          final frame = await codec.getNextFrame();
          final img = frame.image;
          if (img.width > 0 && img.height > 0) {
            ratio = img.width / img.height;
          }
        } catch (_) {}
        VideoThumbnailCache.set(blobId, thumbBytes, ratio);
        return thumbBytes;
      }
    }
  } catch (_) {}
  return null;
}

Future<Uint8List?> extractPlatformVideoThumbnail({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async {
  final cached = VideoThumbnailCache.getThumbnail(blobId);
  if (cached != null) return cached;

  final loaded = await loadPlatformVideoThumbnail(blobId);
  if (loaded != null) return loaded;

  try {
    final path = await prepareVideoFilePath(
      blobId: blobId,
      bytes: bytes,
      name: name,
    );
    final plugin = FcNativeVideoThumbnail();
    Uint8List? thumb;
    try {
      thumb = await plugin.saveThumbnailToBytes(
        srcFile: path,
        width: 720,
        height: 720,
      );
    } catch (_) {}

    if (thumb == null && Platform.isLinux) {
      try {
        final file = await _getThumbnailFile(blobId);
        final result = await Process.run('ffmpeg', [
          '-ss',
          '00:00:00.100',
          '-i',
          path,
          '-frames:v',
          '1',
          '-q:v',
          '2',
          file.path,
          '-y',
        ]);
        if (result.exitCode == 0 && await file.exists()) {
          thumb = await file.readAsBytes();
        }
      } catch (_) {}
    }

    if (thumb != null && thumb.isNotEmpty) {
      final file = await _getThumbnailFile(blobId);
      await file.writeAsBytes(thumb, flush: true);
      double ratio = 16 / 9;
      try {
        final codec = await ui.instantiateImageCodec(thumb);
        final frame = await codec.getNextFrame();
        final img = frame.image;
        if (img.width > 0 && img.height > 0) {
          ratio = img.width / img.height;
        }
      } catch (_) {}
      VideoThumbnailCache.set(blobId, thumb, ratio);
      return thumb;
    }
  } catch (_) {}
  return null;
}

Future<String?> getPlatformVideoFilePath({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async {
  return prepareVideoFilePath(blobId: blobId, bytes: bytes, name: name);
}
