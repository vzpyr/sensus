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

Uint8List sanitizeMp4FrameRates(Uint8List input) {
  final bytes = Uint8List.fromList(input);
  final byteData = ByteData.sublistView(bytes);

  void scanBoxes(int start, int end) {
    int offset = start;
    while (offset + 8 <= end) {
      int size = byteData.getUint32(offset);
      final name = String.fromCharCodes(bytes.sublist(offset + 4, offset + 8));
      int headerSize = 8;
      if (size == 1) {
        if (offset + 16 > end) break;
        size = byteData.getUint64(offset + 8);
        headerSize = 16;
      } else if (size == 0) {
        size = end - offset;
      }
      if (size < headerSize) break;
      final boxEnd = (offset + size).clamp(offset + headerSize, end);

      if (name == 'moov' ||
          name == 'trak' ||
          name == 'mdia' ||
          name == 'minf' ||
          name == 'stbl') {
        scanBoxes(offset + headerSize, boxEnd);
      } else if (name == 'stts') {
        final contentOffset = offset + headerSize;
        if (contentOffset + 8 <= boxEnd) {
          final entryCount = byteData.getUint32(contentOffset + 4);
          int entryOffset = contentOffset + 8;
          for (int i = 0; i < entryCount && entryOffset + 8 <= boxEnd; i++) {
            final delta = byteData.getUint32(entryOffset + 4);
            if (delta > 0 && delta < 750) {
              byteData.setUint32(entryOffset + 4, 1500);
            }
            entryOffset += 8;
          }
        }
      }

      offset = boxEnd;
    }
  }

  try {
    scanBoxes(0, bytes.length);
  } catch (_) {}

  return bytes;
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
    final cleanBytes = sanitizeMp4FrameRates(bytes);
    await file.writeAsBytes(cleanBytes, flush: true);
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
  return VideoPlayerController.file(File(path));
}

Future<Uint8List?> extractPlatformVideoThumbnail({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async {
  final cached = VideoThumbnailCache.getThumbnail(blobId);
  if (cached != null) return cached;

  try {
    final tempDir = await getTemporaryDirectory();
    final thumbFile = File('${tempDir.path}/thumb_$blobId.jpg');
    if (await thumbFile.exists()) {
      final thumbBytes = await thumbFile.readAsBytes();
      final completer = Completer<void>();
      ui.decodeImageFromList(thumbBytes, (img) {
        if (img.width > 0 && img.height > 0) {
          VideoThumbnailCache.set(blobId, thumbBytes, img.width / img.height);
        }
        completer.complete();
      });
      await completer.future;
      return thumbBytes;
    }

    final path = await prepareVideoFilePath(
      blobId: blobId,
      bytes: bytes,
      name: name,
    );
    final plugin = FcNativeVideoThumbnail();
    final thumb = await plugin.saveThumbnailToBytes(
      srcFile: path,
      width: 720,
      height: 720,
    );
    if (thumb != null) {
      await thumbFile.writeAsBytes(thumb, flush: true);
      final completer = Completer<void>();
      ui.decodeImageFromList(thumb, (img) {
        if (img.width > 0 && img.height > 0) {
          VideoThumbnailCache.set(blobId, thumb, img.width / img.height);
        }
        completer.complete();
      });
      await completer.future;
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
