import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class _Base64ImageCache {
  static final Map<String, Uint8List> _cache = {};

  static Uint8List? getBytes(String uri) {
    var cached = _cache[uri];
    if (cached != null) return cached;
    try {
      final commaIndex = uri.indexOf(',');
      final base64String = commaIndex != -1
          ? uri.substring(commaIndex + 1)
          : uri;
      cached = base64Decode(base64String);
      if (_cache.length >= 60) {
        _cache.remove(_cache.keys.first);
      }
      _cache[uri] = cached;
      return cached;
    } catch (error) {
      debugPrint('Invalid base64 image data: $error');
      return null;
    }
  }
}

class NoteImageAttachment extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final Alignment alignment;
  final int? cacheWidth;
  final int? cacheHeight;

  const NoteImageAttachment({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.fitWidth,
    this.alignment = Alignment.center,
    this.cacheWidth,
    this.cacheHeight,
  });

  Widget _buildImage(BuildContext context) {
    final theme = Theme.of(context);
    final errorPlaceholder = AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: theme.colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(
            Icons.broken_image_rounded,
            color: theme.colorScheme.outline,
          ),
        ),
      ),
    );

    if (imageUrl.startsWith('data:image/')) {
      final bytes = _Base64ImageCache.getBytes(imageUrl);
      if (bytes == null) {
        return errorPlaceholder;
      }
      final isGif = imageUrl.startsWith('data:image/gif');
      return Image.memory(
        bytes,
        fit: fit,
        alignment: alignment,
        cacheWidth: isGif ? null : cacheWidth,
        cacheHeight: isGif ? null : cacheHeight,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => errorPlaceholder,
      );
    }

    if (imageUrl.startsWith('assets/')) {
      return Image.asset(
        imageUrl,
        fit: fit,
        alignment: alignment,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => errorPlaceholder,
      );
    }

    final effectiveUrl =
        kIsWeb &&
            (imageUrl.startsWith('http://') ||
                imageUrl.startsWith('https://')) &&
            !imageUrl.startsWith('https://wsrv.nl/?url=')
        ? 'https://wsrv.nl/?url=${Uri.encodeComponent(imageUrl)}'
        : imageUrl;

    return Image.network(
      effectiveUrl,
      fit: fit,
      alignment: alignment,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => errorPlaceholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: _buildImage(context));
  }
}
