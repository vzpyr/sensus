import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

const int imagePreviewCacheWidth = 600;
const int attachmentImageCacheWidth = 800;
const int formImageCacheWidth = 400;
const int editorImageCacheWidth = 1080;
const int storageImageMaxDimension = 1920;

Uint8List _compressImageSync(Uint8List source) {
  if (source.isEmpty) return source;

  if (source.length >= 4 &&
      source[0] == 0x47 &&
      source[1] == 0x49 &&
      source[2] == 0x46 &&
      source[3] == 0x38) {
    return source;
  }

  try {
    final image = img.decodeImage(source);
    if (image == null) return source;

    if (image.numFrames > 1) {
      return source;
    }

    final longest = image.width > image.height ? image.width : image.height;
    img.Image processed = image;
    if (longest > storageImageMaxDimension) {
      final scale = storageImageMaxDimension / longest;
      final targetWidth = (image.width * scale).round();
      final targetHeight = (image.height * scale).round();
      processed = img.copyResize(
        image,
        width: targetWidth,
        height: targetHeight,
        interpolation: img.Interpolation.linear,
      );
    }

    if (processed.hasAlpha) {
      final png = img.encodePng(processed, level: 6);
      return Uint8List.fromList(png);
    } else {
      final jpg = img.encodeJpg(processed, quality: 82);
      return Uint8List.fromList(jpg);
    }
  } catch (_) {
    return source;
  }
}

Future<Uint8List> prepareImageBytes(Uint8List source) async {
  if (source.length < 100 * 1024) {
    return _compressImageSync(source);
  }
  return compute(_compressImageSync, source);
}

String imageMimeTypeFor(XFile file) {
  final declared = file.mimeType;
  if (declared != null && declared.startsWith('image/')) return declared;
  final name = file.name.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.gif')) return 'image/gif';
  if (name.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}
