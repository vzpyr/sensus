import 'dart:io';
import 'dart:typed_data';

import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

Future<String> prepareVideoFilePath({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async {
  final tempDir = await getTemporaryDirectory();
  final sanitized = (name != null && name.isNotEmpty)
      ? name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
      : 'video.mp4';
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
  return VideoPlayerController.file(File(path));
}

Future<Uint8List?> extractPlatformVideoThumbnail({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async {
  try {
    final path = await prepareVideoFilePath(
      blobId: blobId,
      bytes: bytes,
      name: name,
    );
    final plugin = FcNativeVideoThumbnail();
    return await plugin.saveThumbnailToBytes(
      srcFile: path,
      width: 720,
      height: 720,
    );
  } catch (_) {
    return null;
  }
}

Future<String?> getPlatformVideoFilePath({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async {
  return prepareVideoFilePath(blobId: blobId, bytes: bytes, name: name);
}
