import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../services/blob_cache_service.dart';
import '../../theme/sensus_tokens.dart';

class NoteImageAttachment extends StatefulWidget {
  static Future<Uint8List> Function(String blobId)? defaultBlobLoader;
  static Future<bool> Function(String blobId)? defaultBlobDownloadedChecker;

  final String? blobId;
  final String? imageUrl;
  final Future<Uint8List> Function(String blobId)? loadBlobBytes;
  final Future<bool> Function(String blobId)? isBlobDownloaded;
  final BoxFit fit;
  final Alignment alignment;
  final int? cacheWidth;
  final int? cacheHeight;

  const NoteImageAttachment({
    super.key,
    this.blobId,
    this.imageUrl,
    this.loadBlobBytes,
    this.isBlobDownloaded,
    this.fit = BoxFit.fitWidth,
    this.alignment = Alignment.center,
    this.cacheWidth,
    this.cacheHeight,
  }) : assert(blobId != null || imageUrl != null);

  @override
  State<NoteImageAttachment> createState() => _NoteImageAttachmentState();
}

class _NoteImageAttachmentState extends State<NoteImageAttachment> {
  Uint8List? _bytes;
  bool _loading = false;
  bool _error = false;
  bool _isDownloaded = true;

  @override
  void initState() {
    super.initState();
    _resolveBlob();
  }

  @override
  void didUpdateWidget(covariant NoteImageAttachment oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.blobId != oldWidget.blobId) {
      _resolveBlob();
    }
  }

  Future<void> _resolveBlob({bool forceDownload = false}) async {
    final blobId = widget.blobId;
    if (blobId == null || blobId.isEmpty) {
      _bytes = null;
      return;
    }

    final cached = BlobCacheService().get(blobId);
    if (cached != null) {
      _bytes = cached;
      _loading = false;
      _error = false;
      _isDownloaded = true;
      return;
    }

    final checker =
        widget.isBlobDownloaded ??
        NoteImageAttachment.defaultBlobDownloadedChecker;
    if (checker != null && !forceDownload) {
      final downloaded = await checker(blobId);
      if (!downloaded && mounted) {
        setState(() {
          _isDownloaded = false;
          _loading = false;
        });
        return;
      }
    }

    final loader =
        widget.loadBlobBytes ?? NoteImageAttachment.defaultBlobLoader;
    if (loader == null) {
      _error = true;
      return;
    }

    _loading = true;
    _error = false;
    loader(blobId)
        .then((bytes) {
          if (!mounted) return;
          BlobCacheService().put(blobId, bytes);
          setState(() {
            _bytes = bytes;
            _loading = false;
            _isDownloaded = true;
          });
        })
        .catchError((_) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = true;
          });
        });
  }

  Widget _buildPlaceholder(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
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
  }

  Widget _buildCloudPlaceholder(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: InkWell(
        onTap: () => _resolveBlob(forceDownload: true),
        child: ColoredBox(
          color: theme.colorScheme.surfaceContainerHighest,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_download_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: SensusSpacing.xs),
                Text(
                  'Download image',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: theme.colorScheme.surfaceContainerHighest,
        child: const Center(child: CircularProgressIndicator.adaptive()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.blobId != null) {
      if (_error) return _buildPlaceholder(context);
      if (!_isDownloaded && _bytes == null && !_loading) {
        return _buildCloudPlaceholder(context);
      }
      if (_loading && _bytes == null) return _buildLoading(context);
      if (_bytes != null) {
        return RepaintBoundary(
          child: Image.memory(
            _bytes!,
            fit: widget.fit,
            alignment: widget.alignment,
            cacheWidth: widget.cacheWidth,
            cacheHeight: widget.cacheHeight,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => _buildPlaceholder(context),
          ),
        );
      }
      return _buildPlaceholder(context);
    }

    final url = widget.imageUrl ?? '';
    if (url.startsWith('assets/')) {
      return RepaintBoundary(
        child: Image.asset(
          url,
          fit: widget.fit,
          alignment: widget.alignment,
          cacheWidth: widget.cacheWidth,
          cacheHeight: widget.cacheHeight,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => _buildPlaceholder(context),
        ),
      );
    }

    final effectiveUrl =
        kIsWeb &&
            (url.startsWith('http://') || url.startsWith('https://')) &&
            !url.startsWith('https://wsrv.nl/?url=')
        ? 'https://wsrv.nl/?url=${Uri.encodeComponent(url)}'
        : url;

    return RepaintBoundary(
      child: Image.network(
        effectiveUrl,
        fit: widget.fit,
        alignment: widget.alignment,
        cacheWidth: widget.cacheWidth,
        cacheHeight: widget.cacheHeight,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _buildPlaceholder(context),
      ),
    );
  }
}
