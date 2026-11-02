import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/note_attachment.dart';
import '../screens/full_screen_video_player_screen.dart';
import '../services/blob_cache_service.dart';
import '../services/video_playback_platform.dart';
import '../theme/sensus_tokens.dart';
import '../utils/media_utils.dart';

class NoteVideoCard extends StatefulWidget {
  static Future<Uint8List> Function(String blobId)? defaultBlobLoader;

  final NoteAttachment attachment;
  final ValueChanged<NoteAttachment>? onUpdated;
  final VoidCallback onDeleted;
  final bool showDeleteAction;
  final Future<Uint8List> Function(String blobId)? loadBlobBytes;

  const NoteVideoCard({
    super.key,
    required this.attachment,
    this.onUpdated,
    required this.onDeleted,
    this.showDeleteAction = true,
    this.loadBlobBytes,
  });

  @override
  State<NoteVideoCard> createState() => _NoteVideoCardState();
}

class _NoteVideoCardState extends State<NoteVideoCard> {
  VideoPlayerController? _controller;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadVideo();
  }

  @override
  void didUpdateWidget(covariant NoteVideoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attachment.blobId != widget.attachment.blobId) {
      _controller?.dispose();
      _controller = null;
      _loadVideo();
    }
  }

  Future<void> _loadVideo() async {
    final blobId = widget.attachment.blobId;
    if (blobId.isEmpty) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      Uint8List? bytes = BlobCacheService().get(blobId);
      if (bytes == null) {
        final loader = widget.loadBlobBytes ?? NoteVideoCard.defaultBlobLoader;
        if (loader == null) throw StateError('No blob loader available');
        bytes = await loader(blobId);
        BlobCacheService().put(blobId, bytes);
      }

      final controller = await createPlatformVideoController(
        blobId: blobId,
        bytes: bytes,
        name: widget.attachment.name,
        mimeType: widget.attachment.mimeType,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      if (widget.attachment.durationMs == null ||
          widget.attachment.durationMs == 0) {
        final durMs = controller.value.duration.inMilliseconds;
        if (durMs > 0) {
          widget.onUpdated?.call(widget.attachment.copyWith(durationMs: durMs));
        }
      }

      setState(() {
        _controller = controller;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _openFullScreen(BuildContext context) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenVideoPlayerScreen(
          attachment: widget.attachment,
          controller: controller,
          loadBlobBytes: widget.loadBlobBytes,
        ),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = _controller;
    final isInitialized = controller != null && controller.value.isInitialized;
    final aspectRatio = isInitialized && controller.value.aspectRatio > 0
        ? controller.value.aspectRatio
        : 16 / 9;
    final duration = isInitialized
        ? controller.value.duration
        : Duration(milliseconds: widget.attachment.durationMs ?? 0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Card.outlined(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isInitialized ? () => _openFullScreen(context) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240.0),
              child: AspectRatio(
                aspectRatio: aspectRatio,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_isLoading)
                      ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Center(child: CircularProgressIndicator()),
                      )
                    else if (_hasError)
                      ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: Center(
                          child: Icon(
                            Icons.videocam_off_outlined,
                            color: theme.colorScheme.error,
                          ),
                        ),
                      )
                    else
                      VideoPlayer(controller!),
                    if (isInitialized)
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
                          tooltip: 'Remove',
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
                            child: Text(
                              widget.attachment.name,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onInverseSurface,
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
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
