import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

Future<VideoPlayerController> createPlatformVideoController({
  required String blobId,
  required Uint8List bytes,
  String? name,
  String? mimeType,
}) async {
  final tempDir = await getTemporaryDirectory();
  final sanitized = (name != null && name.isNotEmpty)
      ? name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
      : 'video.mp4';
  final file = File('${tempDir.path}/video_${blobId}_$sanitized');
  if (!await file.exists() || await file.length() != bytes.length) {
    await file.writeAsBytes(bytes, flush: true);
  }
  return VideoPlayerController.file(file);
}
