import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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
    extends State<FullScreenVideoPlayerScreen>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _ownsController = false;
  bool _isLoading = false;
  bool _hasError = false;
  bool _controlsVisible = true;
  bool _controlsFullyHidden = false;
  bool _isDragging = false;
  double? _dragValue;
  Timer? _hideTimer;
  int? _savedPositionMs;
  bool _wasPlayingBeforePause = false;
  final ValueNotifier<bool> _isPlayingNotifier = ValueNotifier<bool>(false);
  Uint8List? _thumbnailBytes;
  bool _isPopping = false;
  Animation<double>? _routeAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final blobId = widget.attachment.blobId;
    _thumbnailBytes = VideoThumbnailCache.getThumbnail(blobId);
    if (_thumbnailBytes == null) {
      loadPlatformVideoThumbnail(blobId).then((thumb) {
        if (mounted && thumb != null) {
          setState(() => _thumbnailBytes = thumb);
        }
      });
    }
    if (widget.controller != null) {
      _controller = widget.controller;
      _ownsController = false;
      _controller!.addListener(_onControllerUpdate);
      _isPlayingNotifier.value = _controller!.value.isPlaying;
      if (!_controller!.value.isPlaying) {
        _controller!.play();
        _isPlayingNotifier.value = true;
      }
      _startHideTimer();
    } else {
      _ownsController = true;
      _initializeInternalController(autoPlay: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (_routeAnimation != animation) {
      _routeAnimation?.removeStatusListener(_onRouteAnimationStatus);
      _routeAnimation = animation;
      _routeAnimation?.addStatusListener(_onRouteAnimationStatus);
    }
  }

  void _onRouteAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.reverse) {
      if (!_isPopping && mounted) {
        _controller?.pause();
        setState(() {
          _isPopping = true;
        });
      }
    } else if (status == AnimationStatus.completed) {
      if (_isPopping && mounted) {
        setState(() {
          _isPopping = false;
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _hideTimer?.cancel();
      if (_controller != null && _controller!.value.isInitialized) {
        _wasPlayingBeforePause = _controller!.value.isPlaying;
        _savedPositionMs = _controller!.value.position.inMilliseconds;
        _controller!.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_hasError || _controller?.value.hasError == true) {
        _initializeInternalController(
          initialPositionMs: _savedPositionMs,
          autoPlay: _wasPlayingBeforePause,
        );
      } else if (_controller != null && _wasPlayingBeforePause) {
        _controller!.play();
        _startHideTimer();
      }
    }
  }

  Future<void> _initializeInternalController({
    int? initialPositionMs,
    bool autoPlay = false,
  }) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final oldController = _controller;
      if (oldController != null && _ownsController) {
        oldController.removeListener(_onControllerUpdate);
        await oldController.dispose();
      }

      final blobId = widget.attachment.blobId;
      String? videoPath = await findExistingVideoFilePath(
        blobId: blobId,
        name: widget.attachment.name,
        expectedSize: widget.attachment.sizeBytes,
      );

      VideoPlayerController controller;
      if (videoPath != null) {
        controller = await createPlatformVideoControllerFromPath(videoPath);
      } else {
        Uint8List? bytes = BlobCacheService().get(blobId);
        if (bytes == null) {
          final loader =
              widget.loadBlobBytes ?? NoteVideoCard.defaultBlobLoader;
          if (loader == null) throw StateError('No blob loader available');
          bytes = await loader(blobId);
          BlobCacheService().put(blobId, bytes);
        }

        controller = await createPlatformVideoController(
          blobId: blobId,
          bytes: bytes,
          name: widget.attachment.name,
          mimeType: widget.attachment.mimeType,
        );
      }

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      if (initialPositionMs != null && initialPositionMs > 0) {
        await controller.seekTo(Duration(milliseconds: initialPositionMs));
      }

      controller.addListener(_onControllerUpdate);
      _isPlayingNotifier.value = controller.value.isPlaying;

      if (autoPlay) {
        await controller.play();
        _isPlayingNotifier.value = true;
        _startHideTimer();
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

  void _onControllerUpdate() {
    if (!mounted) return;
    final controller = _controller;
    if (controller == null) return;

    if (controller.value.isPlaying != _isPlayingNotifier.value) {
      _isPlayingNotifier.value = controller.value.isPlaying;
    }

    if (controller.value.hasError && !_hasError) {
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
      return;
    }

    if (controller.value.position >= controller.value.duration &&
        !_controlsVisible) {
      setState(() {
        _controlsVisible = true;
        _controlsFullyHidden = false;
      });
      _hideTimer?.cancel();
    }
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted &&
          _controller?.value.isPlaying == true &&
          !_isDragging &&
          _controlsVisible) {
        setState(() {
          _controlsVisible = false;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _controlsVisible = !_controlsVisible;
      if (_controlsVisible) {
        _controlsFullyHidden = false;
      }
    });
    if (_controlsVisible && _controller?.value.isPlaying == true) {
      _startHideTimer();
    } else {
      _hideTimer?.cancel();
    }
  }

  void _togglePlay() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
      _isPlayingNotifier.value = false;
      _hideTimer?.cancel();
      if (!_controlsVisible) {
        setState(() {
          _controlsVisible = true;
          _controlsFullyHidden = false;
        });
      }
    } else {
      if (controller.value.position >= controller.value.duration) {
        controller.seekTo(Duration.zero);
      }
      controller.play();
      _isPlayingNotifier.value = true;
      _startHideTimer();
    }
  }

  void _seekTo(Duration target) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    controller.seekTo(target);
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteAnimationStatus);
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _isPlayingNotifier.dispose();
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onControllerUpdate);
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
    final isInitialized = controller?.value.isInitialized ?? false;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          _controller?.pause();
          if (!_isPopping && mounted) {
            setState(() {
              _isPopping = true;
            });
          }
        }
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: _toggleControls,
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : _hasError
                        ? Icon(
                            Icons.videocam_off_outlined,
                            color: theme.colorScheme.error,
                          )
                        : (isInitialized && controller != null && !_isPopping)
                        ? AspectRatio(
                            aspectRatio: controller.value.aspectRatio > 0
                                ? controller.value.aspectRatio
                                : 16 / 9,
                            child: VideoPlayer(controller),
                          )
                        : (_thumbnailBytes != null)
                        ? AspectRatio(
                            aspectRatio:
                                (controller != null &&
                                    controller.value.aspectRatio > 0)
                                ? controller.value.aspectRatio
                                : (VideoThumbnailCache.getAspectRatio(
                                        widget.attachment.blobId,
                                      ) ??
                                      16 / 9),
                            child: Image.memory(
                              _thumbnailBytes!,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
              if (!_controlsFullyHidden)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: AnimatedOpacity(
                    opacity: _controlsVisible ? 1.0 : 0.0,
                    duration: Durations.short4,
                    curve: Easing.standard,
                    onEnd: () {
                      if (!_controlsVisible && mounted) {
                        setState(() {
                          _controlsFullyHidden = true;
                        });
                      }
                    },
                    child: IgnorePointer(
                      ignoring: !_controlsVisible,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SensusSpacing.sm,
                            vertical: SensusSpacing.xs,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.arrow_back_rounded),
                                tooltip: 'Back',
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(width: SensusSpacing.sm),
                              Expanded(
                                child: Text(
                                  widget.attachment.name.isNotEmpty
                                      ? widget.attachment.name
                                      : 'Video',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (isInitialized && controller != null && !_controlsFullyHidden)
                Positioned.fill(
                  child: AnimatedOpacity(
                    opacity: _controlsVisible ? 1.0 : 0.0,
                    duration: Durations.short4,
                    curve: Easing.standard,
                    child: IgnorePointer(
                      ignoring: !_controlsVisible,
                      child: Center(
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _isPlayingNotifier,
                          builder: (context, isPlaying, child) {
                            return IconButton.filled(
                              icon: Icon(
                                isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              tooltip: isPlaying ? 'Pause' : 'Play',
                              onPressed: _togglePlay,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              if (isInitialized && controller != null && !_controlsFullyHidden)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: AnimatedOpacity(
                    opacity: _controlsVisible ? 1.0 : 0.0,
                    duration: Durations.short4,
                    curve: Easing.standard,
                    child: IgnorePointer(
                      ignoring: !_controlsVisible,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SensusSpacing.lg,
                          vertical: SensusSpacing.md,
                        ),
                        child: ValueListenableBuilder<VideoPlayerValue>(
                          valueListenable: controller,
                          builder: (context, value, child) {
                            final duration = value.duration;
                            final position = value.position;
                            final maxMs = duration.inMilliseconds.toDouble();
                            final curMs = _isDragging && _dragValue != null
                                ? _dragValue!.clamp(0.0, maxMs).toDouble()
                                : position.inMilliseconds
                                      .clamp(0, duration.inMilliseconds)
                                      .toDouble();
                            final displaySeconds =
                                _isDragging && _dragValue != null
                                ? (_dragValue! / 1000).round()
                                : position.inSeconds;

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Slider(
                                  value: maxMs > 0 ? curMs : 0.0,
                                  max: maxMs > 0 ? maxMs : 1.0,
                                  onChangeStart: (_) {
                                    setState(() {
                                      _isDragging = true;
                                    });
                                    _hideTimer?.cancel();
                                  },
                                  onChanged: maxMs > 0
                                      ? (val) {
                                          setState(() {
                                            _dragValue = val;
                                          });
                                        }
                                      : null,
                                  onChangeEnd: maxMs > 0
                                      ? (val) {
                                          _seekTo(
                                            Duration(milliseconds: val.round()),
                                          );
                                          setState(() {
                                            _isDragging = false;
                                            _dragValue = null;
                                          });
                                          if (value.isPlaying) {
                                            _startHideTimer();
                                          }
                                        }
                                      : null,
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      formatDuration(displaySeconds),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    Text(
                                      formatDuration(duration.inSeconds),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
