import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/note_attachment.dart';
import '../../screens/full_screen_video_player_screen.dart';
import '../../services/blob_cache_service.dart';
import '../../platform/video_playback/video_playback_platform.dart';
import '../../scope/vault_scope.dart';
import '../../theme/sensus_tokens.dart';
import '../../utils/media_utils.dart';
import '../../utils/search_highlight_helper.dart';

class NoteVideoCard extends StatefulWidget {
  final NoteAttachment attachment;
  final ValueChanged<NoteAttachment>? onUpdated;
  final VoidCallback onDeleted;
  final bool showDeleteAction;
  final Future<Uint8List> Function(String blobId)? loadBlobBytes;
  final String? searchQuery;
  final TextRange? activeMatchRange;
  final bool isTargetActive;

  const NoteVideoCard({
    super.key,
    required this.attachment,
    this.onUpdated,
    required this.onDeleted,
    this.showDeleteAction = true,
    this.loadBlobBytes,
    this.searchQuery,
    this.activeMatchRange,
    this.isTargetActive = false,
  });

  @override
  State<NoteVideoCard> createState() => _NoteVideoCardState();
}

class _NoteVideoCardState extends State<NoteVideoCard> {
  Uint8List? _thumbnailBytes;
  double _aspectRatio = 16 / 9;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final blobId = widget.attachment.blobId;
    final cachedThumb = VideoThumbnailCache.getThumbnail(blobId);
    final cachedRatio = VideoThumbnailCache.getAspectRatio(blobId);
    if (cachedThumb != null) {
      _thumbnailBytes = cachedThumb;
      _isLoading = false;
    }
    if (cachedRatio != null) {
      _aspectRatio = cachedRatio;
    }
    if (_thumbnailBytes == null) {
      _loadThumbnail();
    }
  }

  @override
  void didUpdateWidget(covariant NoteVideoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attachment.blobId != widget.attachment.blobId) {
      final blobId = widget.attachment.blobId;
      final cachedThumb = VideoThumbnailCache.getThumbnail(blobId);
      final cachedRatio = VideoThumbnailCache.getAspectRatio(blobId);
      if (cachedThumb != null) {
        setState(() {
          _thumbnailBytes = cachedThumb;
          _isLoading = false;
          if (cachedRatio != null) _aspectRatio = cachedRatio;
        });
      } else {
        _loadThumbnail();
      }
    }
  }

  Future<void> _loadThumbnail() async {
    final blobId = widget.attachment.blobId;
    if (blobId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    final fastThumb = await loadPlatformVideoThumbnail(blobId);
    if (fastThumb != null && mounted) {
      final cachedRatio = VideoThumbnailCache.getAspectRatio(blobId);
      setState(() {
        _thumbnailBytes = fastThumb;
        if (cachedRatio != null) _aspectRatio = cachedRatio;
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      Uint8List? bytes = BlobCacheService().get(blobId);
      if (bytes == null) {
        final loader =
            widget.loadBlobBytes ??
            (mounted ? VaultScope.maybeOf(context)?.readBlobBytes : null);
        if (loader != null) {
          bytes = await loader(blobId);
          BlobCacheService().put(blobId, bytes);
        }
      }

      if (bytes != null && bytes.isNotEmpty) {
        final thumb = await extractPlatformVideoThumbnail(
          blobId: blobId,
          bytes: bytes,
          name: widget.attachment.name,
        );
        if (thumb != null && mounted) {
          final cachedRatio = VideoThumbnailCache.getAspectRatio(blobId);
          if (cachedRatio != null) {
            setState(() {
              _thumbnailBytes = thumb;
              _aspectRatio = cachedRatio;
              _isLoading = false;
            });
            return;
          }
          double ratio = 16 / 9;
          try {
            final codec = await ui.instantiateImageCodec(thumb);
            final frame = await codec.getNextFrame();
            final img = frame.image;
            if (img.width > 0 && img.height > 0) {
              ratio = img.width / img.height;
            }
          } catch (_) {}
          if (!mounted) return;
          setState(() {
            _thumbnailBytes = thumb;
            _aspectRatio = ratio;
            VideoThumbnailCache.set(blobId, thumb, _aspectRatio);
            _isLoading = false;
          });
          return;
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _openFullScreen(BuildContext context) {
    final blobLoader =
        widget.loadBlobBytes ?? VaultScope.maybeOf(context)?.readBlobBytes;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenVideoPlayerScreen(
          attachment: widget.attachment,
          loadBlobBytes: blobLoader,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = Duration(milliseconds: widget.attachment.durationMs ?? 0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56.0, maxHeight: 240.0),
          child: Card.outlined(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openFullScreen(context),
              child: AspectRatio(
                aspectRatio: _aspectRatio,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final maxBound = (constraints.maxWidth - SensusSpacing.xxl)
                        .clamp(0.0, double.infinity);
                    final maxLabelWidth = (constraints.maxWidth * 0.6).clamp(
                      0.0,
                      maxBound,
                    );

                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        if (_isLoading)
                          ColoredBox(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else if (_thumbnailBytes != null)
                          SizedBox.expand(
                            child: Image.memory(
                              _thumbnailBytes!,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          ColoredBox(
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: Center(
                              child: Icon(
                                Icons.videocam_outlined,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        IconButton.filledTonal(
                          icon: const Icon(Icons.play_arrow_rounded),
                          tooltip: 'Play',
                          onPressed: () => _openFullScreen(context),
                        ),
                        if (widget.showDeleteAction)
                          Positioned(
                            top: SensusSpacing.sm,
                            right: SensusSpacing.sm,
                            child: IconButton.filledTonal(
                              icon: const Icon(Icons.delete_outline_rounded),
                              tooltip: 'Delete video',
                              onPressed: widget.onDeleted,
                            ),
                          ),
                        if (widget.attachment.name.isNotEmpty)
                          Positioned(
                            bottom: SensusSpacing.sm,
                            left: SensusSpacing.sm,
                            child: Material(
                              color: theme.colorScheme.inverseSurface,
                              shape: const StadiumBorder(),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: SensusSpacing.sm,
                                  vertical: SensusSpacing.xs,
                                ),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: maxLabelWidth,
                                  ),
                                  child: SearchHighlightedText(
                                    text: widget.attachment.name,
                                    searchQuery: widget.searchQuery ?? '',
                                    activeRange: widget.activeMatchRange,
                                    isTargetActive: widget.isTargetActive,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onInverseSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (duration > Duration.zero)
                          Positioned(
                            bottom: SensusSpacing.sm,
                            right: SensusSpacing.sm,
                            child: Material(
                              color: theme.colorScheme.inverseSurface,
                              shape: const StadiumBorder(),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: SensusSpacing.sm,
                                  vertical: SensusSpacing.xs,
                                ),
                                child: Text(
                                  formatDuration(duration.inSeconds),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onInverseSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
