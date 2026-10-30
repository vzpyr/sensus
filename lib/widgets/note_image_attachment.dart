import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/sensus_tokens.dart';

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
  final BorderRadius? borderRadius;
  final double? height;
  final double? width;
  final int? cacheWidth;
  final int? cacheHeight;

  const NoteImageAttachment({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.fitWidth,
    this.borderRadius,
    this.height,
    this.width,
    this.cacheWidth,
    this.cacheHeight,
  });

  Widget _buildImage(BuildContext context) {
    final theme = Theme.of(context);
    final errorPlaceholder = Container(
      width: width,
      height: height ?? SensusMetrics.imageAttachmentHeight,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.broken_image_rounded,
          color: theme.colorScheme.outline,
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
        width: width,
        height: height,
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
        width: width,
        height: height,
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
      width: width,
      height: height,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => errorPlaceholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageWidget = _buildImage(context);
    final content = borderRadius != null
        ? ClipRRect(borderRadius: borderRadius!, child: imageWidget)
        : imageWidget;
    return RepaintBoundary(child: content);
  }
}
