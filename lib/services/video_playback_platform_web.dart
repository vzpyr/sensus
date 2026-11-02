import 'dart:js_interop';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

Future<VideoPlayerController> createPlatformVideoController({
  required String blobId,
  required Uint8List bytes,
  String? name,
  String? mimeType,
}) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType ?? 'video/mp4'),
  );
  final url = web.URL.createObjectURL(blob);
  return VideoPlayerController.networkUrl(Uri.parse(url));
}

Future<Uint8List?> extractPlatformVideoThumbnail({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async => null;

Future<String?> getPlatformVideoFilePath({
  required String blobId,
  required Uint8List bytes,
  String? name,
}) async => null;
