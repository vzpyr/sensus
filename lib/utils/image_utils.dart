import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

const storageImageMaxDimension = 1280;

Future<Uint8List> prepareImageBytes(Uint8List source) async {
  if (source.isEmpty) return source;

  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(source);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final longest = descriptor.width > descriptor.height
        ? descriptor.width
        : descriptor.height;
    if (longest <= storageImageMaxDimension) return source;

    final scale = storageImageMaxDimension / longest;
    final targetWidth = (descriptor.width * scale).round();
    final targetHeight = (descriptor.height * scale).round();
    codec = await descriptor.instantiateCodec(
      targetWidth: targetWidth,
      targetHeight: targetHeight,
    );

    final frame = await codec.getNextFrame();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return source;
    return data.buffer.asUint8List();
  } catch (error) {
    debugPrint('Image resize failed, storing original: $error');
    return source;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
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
