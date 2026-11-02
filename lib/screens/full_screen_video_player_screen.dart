import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../models/note_attachment.dart';
import '../services/blob_cache_service.dart';
import '../services/video_playback_platform.dart';
import '../theme/sensus_tokens.dart';
import '../utils/media_utils.dart';
import '../widgets/note_video_card.dart';

class FullScreenVideoPlayerScreen extends StatefulWidget {
  final NoteAttachment attachment;
  final VideoPlayerController? controller;
  final Future<Uint8List> Function(String blobId)? loadBlobBytes;

  const FullScreenVideoPlayerScreen({
    super.key,
    required this.attachment,
    this.controller,
    this.loadBlobBytes,
  });

  @override
  State<FullScreenVideoPlayerScreen> createState() =>
      _FullScreenVideoPlayerScreenState();
}

class _FullScreenVideoPlayerScreenState
    extends State<FullScreenVideoPlayerScreen> {
  VideoPlayerController? _controller;
  bool _ownsController = false;
  bool _isLoading = false;
  bool _hasError = false;
  bool _isDragging = false;
  double? _dragValue;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller;
      _ownsController = false;
      _controller!.addListener(_onControllerUpdate);
      if (!_controller!.value.isPlaying) {
        _controller!.play();
      }
    } else {
      _ownsController = true;
      _initializeInternalController();
    }
  }

  Future<void> _initializeInternalController() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final blobId = widget.attachment.blobId;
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

      controller.addListener(_onControllerUpdate);
      await controller.play();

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

  void _onControllerUpdate() {
    if (mounted && !_isDragging) {
      setState(() {});
    }
  }

  void _togglePlay() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      if (controller.value.position >= controller.value.duration) {
        controller.seekTo(Duration.zero);
      }
      controller.play();
    }
  }

  void _seekTo(Duration target) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    controller.seekTo(target);
  }

  Future<void> _openInSystemPlayer() async {
    try {
      final blobId = widget.attachment.blobId;
      Uint8List? bytes = BlobCacheService().get(blobId);
      if (bytes == null) {
        final loader = widget.loadBlobBytes ?? NoteVideoCard.defaultBlobLoader;
        if (loader != null) {
          bytes = await loader(blobId);
          BlobCacheService().put(blobId, bytes);
        }
      }
      if (bytes != null) {
        final path = await getPlatformVideoFilePath(
          blobId: blobId,
          bytes: bytes,
          name: widget.attachment.name,
        );
        if (path != null) {
          final uri = Uri.file(path);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri);
          } else {
            await SharePlatform.instance.share(
              ShareParams(
                files: [XFile(path, mimeType: widget.attachment.mimeType)],
              ),
            );
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _shareFile() async {
    try {
      final blobId = widget.attachment.blobId;
      Uint8List? bytes = BlobCacheService().get(blobId);
      if (bytes == null) {
        final loader = widget.loadBlobBytes ?? NoteVideoCard.defaultBlobLoader;
        if (loader != null) {
          bytes = await loader(blobId);
          BlobCacheService().put(blobId, bytes);
        }
      }
      if (bytes != null) {
        final path = await getPlatformVideoFilePath(
          blobId: blobId,
          bytes: bytes,
          name: widget.attachment.name,
        );
        if (path != null) {
          await SharePlatform.instance.share(
            ShareParams(
              files: [XFile(path, mimeType: widget.attachment.mimeType)],
            ),
          );
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onControllerUpdate);
      controller.pause();
      if (_ownsController) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = _controller;
    final isInitialized = controller != null && controller.value.isInitialized;
    final isPlaying = isInitialized && controller.value.isPlaying;
    final duration = isInitialized ? controller.value.duration : Duration.zero;
    final position = isInitialized ? controller.value.position : Duration.zero;
    final maxMs = duration.inMilliseconds.toDouble();
    final curMs = _isDragging && _dragValue != null
        ? _dragValue!.clamp(0.0, maxMs).toDouble()
        : position.inMilliseconds.clamp(0, duration.inMilliseconds).toDouble();
    final displaySeconds = _isDragging && _dragValue != null
        ? (_dragValue! / 1000).round()
        : position.inSeconds;

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.attachment.name.isNotEmpty ? widget.attachment.name : 'Video',
          style: theme.textTheme.titleMedium,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Export file',
            onPressed: _shareFile,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : _hasError
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.videocam_off_outlined,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(height: SensusSpacing.md),
                          Text(
                            'Could not play video in app',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: SensusSpacing.md),
                          FilledButton.icon(
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: const Text('Open in player'),
                            onPressed: _openInSystemPlayer,
                          ),
                        ],
                      )
                    : isInitialized
                    ? GestureDetector(
                        onTap: _togglePlay,
                        behavior: HitTestBehavior.opaque,
                        child: AspectRatio(
                          aspectRatio: controller.value.aspectRatio > 0
                              ? controller.value.aspectRatio
                              : 16 / 9,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              VideoPlayer(controller),
                              if (!isPlaying)
                                IconButton.filled(
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  tooltip: 'Play',
                                  onPressed: _togglePlay,
                                ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            if (isInitialized)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SensusSpacing.lg,
                  vertical: SensusSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Slider(
                      value: maxMs > 0 ? curMs : 0.0,
                      max: maxMs > 0 ? maxMs : 1.0,
                      onChangeStart: (_) {
                        setState(() {
                          _isDragging = true;
                        });
                      },
                      onChanged: maxMs > 0
                          ? (value) {
                              setState(() {
                                _dragValue = value;
                              });
                            }
                          : null,
                      onChangeEnd: maxMs > 0
                          ? (value) {
                              _seekTo(Duration(milliseconds: value.round()));
                              setState(() {
                                _isDragging = false;
                                _dragValue = null;
                              });
                            }
                          : null,
                    ),
                    Row(
                      children: [
                        Text(
                          formatDuration(displaySeconds),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        IconButton.filled(
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          tooltip: isPlaying ? 'Pause' : 'Play',
                          onPressed: _togglePlay,
                        ),
                        const Spacer(),
                        Text(
                          formatDuration(duration.inSeconds),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
