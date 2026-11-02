import 'dart:typed_data';

import 'package:video_player/video_player.dart';

Future<VideoPlayerController> createPlatformVideoController({
  required String blobId,
  required Uint8List bytes,
  String? name,
  String? mimeType,
}) {
  throw UnsupportedError('Video playback is not supported on this platform');
}
