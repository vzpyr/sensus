import 'dart:typed_data';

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

Future<String?> findExistingVideoFilePath({
  required String blobId,
  String? name,
  int? expectedSize,
}) async => null;

Future<VideoPlayerController> createPlatformVideoControllerFromPath(
  String path,
) {
  throw UnsupportedError('Video playback is not supported on this platform');
}

Future<VideoPlayerController> createPlatformVideoController({
  required String blobId,
  required Uint8List bytes,
  String? name,
  String? mimeType,
}) {
  throw UnsupportedError('Video playback is not supported on this platform');
}

Future<Uint8List?> extractPlatformVideoThumbnail({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async => null;

Future<Uint8List?> loadPlatformVideoThumbnail(String blobId) async =>
    VideoThumbnailCache.getThumbnail(blobId);

Future<String?> getPlatformVideoFilePath({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async => null;
