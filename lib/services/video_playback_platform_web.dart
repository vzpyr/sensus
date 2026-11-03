import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

import '../utils/media_utils.dart';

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

Future<String?> findExistingVideoFilePath({
  required String blobId,
  String? name,
  int? expectedSize,
}) async => null;

Future<VideoPlayerController> createPlatformVideoControllerFromPath(
  String path,
) async {
  return VideoPlayerController.networkUrl(Uri.parse(path));
}

Future<VideoPlayerController> createPlatformVideoController({
  required String blobId,
  required Uint8List bytes,
  String? name,
  String? mimeType,
}) async {
  final effectiveMime = (mimeType != null && mimeType.isNotEmpty)
      ? mimeType
      : detectMimeType(name: name, bytes: bytes);
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: effectiveMime),
  );
  final url = web.URL.createObjectURL(blob);
  return VideoPlayerController.networkUrl(Uri.parse(url));
}

Future<Uint8List?> extractPlatformVideoThumbnail({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async {
  final cached = VideoThumbnailCache.getThumbnail(blobId);
  if (cached != null) return cached;

  try {
    final mime = detectMimeType(name: name, bytes: bytes);
    final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
    final blobUrl = web.URL.createObjectURL(blob);
    final video = web.HTMLVideoElement();
    video.src = blobUrl;
    video.muted = true;
    video.playsInline = true;

    final completer = Completer<Uint8List?>();

    void capture() {
      try {
        final width = video.videoWidth;
        final height = video.videoHeight;
        if (width > 0 && height > 0) {
          final canvas = web.HTMLCanvasElement();
          canvas.width = width;
          canvas.height = height;
          final ctx = canvas.context2D;
          ctx.drawImage(video, 0, 0);
          final dataUrl = canvas.toDataURL('image/jpeg', 0.85.toJS);
          final comma = dataUrl.indexOf(',');
          if (comma != -1) {
            final raw = base64Decode(dataUrl.substring(comma + 1));
            final thumb = Uint8List.fromList(raw);
            final ratio = width / height;
            VideoThumbnailCache.set(blobId, thumb, ratio);
            if (!completer.isCompleted) completer.complete(thumb);
            web.URL.revokeObjectURL(blobUrl);
            return;
          }
        }
      } catch (_) {}
      web.URL.revokeObjectURL(blobUrl);
      if (!completer.isCompleted) completer.complete(null);
    }

    video.onloadeddata = ((web.Event _) {
      capture();
    }).toJS;

    video.onerror = ((web.Event _) {
      web.URL.revokeObjectURL(blobUrl);
      if (!completer.isCompleted) completer.complete(null);
    }).toJS;

    video.load();

    return await completer.future.timeout(
      const Duration(seconds: 4),
      onTimeout: () {
        web.URL.revokeObjectURL(blobUrl);
        return null;
      },
    );
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> loadPlatformVideoThumbnail(String blobId) async =>
    VideoThumbnailCache.getThumbnail(blobId);

Future<String?> getPlatformVideoFilePath({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async => null;
