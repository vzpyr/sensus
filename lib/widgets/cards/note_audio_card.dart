import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../../models/note_attachment.dart';
import '../../scope/vault_scope.dart';
import '../../services/blob_cache_service.dart';
import '../../theme/sensus_tokens.dart';
import '../../utils/media_utils.dart';
import '../../utils/search_highlight_helper.dart';
import '../common/sensus_snack_bar.dart';

class NoteAudioCard extends StatefulWidget {
  final NoteAttachment attachment;
  final ValueChanged<NoteAttachment>? onUpdated;
  final VoidCallback onDeleted;
  final bool showDeleteAction;
  final Future<String> Function(Uint8List bytes, {String? mimeType})? storeBlob;
  final Future<Uint8List> Function(String blobId)? loadBlobBytes;
  final String? searchQuery;
  final TextRange? activeMatchRange;
  final bool isTargetActive;

  const NoteAudioCard({
    super.key,
    required this.attachment,
    this.onUpdated,
    required this.onDeleted,
    this.showDeleteAction = true,
    this.storeBlob,
    this.loadBlobBytes,
    this.searchQuery,
    this.activeMatchRange,
    this.isTargetActive = false,
  });

  @override
  State<NoteAudioCard> createState() => _NoteAudioCardState();
}

typedef NoteAudioRecorderCard = NoteAudioCard;

class _NoteAudioCardState extends State<NoteAudioCard> {
  late final AudioRecorder _recorder;
  late final AudioPlayer _player;
  late final SearchHighlightEditingController _nameController;
  late final FocusNode _nameFocusNode;

  bool _isRecording = false;
  int _recordElapsedSeconds = 0;
  Timer? _recordTimer;
  final List<Uint8List> _recordedChunks = [];
  StreamSubscription<Uint8List>? _recordSub;

  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<void>? _completeSub;

  @override
  void initState() {
    super.initState();
    _recorder = AudioRecorder();
    _player = AudioPlayer();
    _nameController = SearchHighlightEditingController(
      text: widget.attachment.name,
    );
    _nameFocusNode = FocusNode();
    _nameFocusNode.addListener(() {
      if (!_nameFocusNode.hasFocus) {
        _syncNameChange();
      }
    });

    if (widget.attachment.durationMs != null &&
        widget.attachment.durationMs! > 0) {
      _totalDuration = Duration(milliseconds: widget.attachment.durationMs!);
    }

    _posSub = _player.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() {
        _currentPosition = pos;
      });
    });

    _durSub = _player.onDurationChanged.listen((dur) {
      if (!mounted) return;
      setState(() {
        _totalDuration = dur;
      });
      if (widget.attachment.durationMs == null ||
          widget.attachment.durationMs == 0) {
        widget.onUpdated?.call(
          widget.attachment.copyWith(durationMs: dur.inMilliseconds),
        );
      }
    });

    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _isPlaying = false;
        _currentPosition = Duration.zero;
      });
    });

    if (widget.attachment.blobId.isEmpty) {
      _isRecording = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startRecording();
      });
    } else if (widget.attachment.durationMs == null ||
        widget.attachment.durationMs == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initSourceDuration();
      });
    }
  }

  @override
  void didUpdateWidget(covariant NoteAudioCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.attachment.name != oldWidget.attachment.name &&
        widget.attachment.name != _nameController.text &&
        !_nameFocusNode.hasFocus) {
      _nameController.text = widget.attachment.name;
    }
  }

  void _syncNameChange([String? value]) {
    final newName = (value ?? _nameController.text).trim();
    if (newName != widget.attachment.name) {
      widget.onUpdated?.call(widget.attachment.copyWith(name: newName));
    }
  }

  @override
  void dispose() {
    if (_isRecording) {
      _recordTimer?.cancel();
      _recordSub?.cancel();
      _recorder.stop().ignore();
    }
    _nameFocusNode.dispose();
    _nameController.dispose();
    _recordTimer?.cancel();
    _recordSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<Uint8List?> _getAudioBytes() async {
    final blobId = widget.attachment.blobId;
    if (blobId.isEmpty) return null;

    final cached = BlobCacheService().get(blobId);
    if (cached != null) return cached;

    final repo = VaultScope.maybeOf(context);
    final loader = widget.loadBlobBytes ?? repo?.readBlobBytes;
    if (loader == null) return null;

    try {
      final bytes = await loader(blobId);
      BlobCacheService().put(blobId, bytes);
      return bytes;
    } catch (_) {
      return null;
    }
  }

  String _resolveAudioMime() {
    if (widget.attachment.mimeType.isNotEmpty) {
      return widget.attachment.mimeType;
    }
    final detected = detectMimeType(name: widget.attachment.name);
    return detected.startsWith('audio/') ? detected : 'audio/aac';
  }

  Future<void> _initSourceDuration() async {
    final bytes = await _getAudioBytes();
    if (bytes == null || bytes.isEmpty) return;
    try {
      final mime = _resolveAudioMime();
      await _player.setSource(BytesSource(bytes, mimeType: mime));
      final dur = await _player.getDuration();
      if (dur != null && dur > Duration.zero && mounted) {
        setState(() {
          _totalDuration = dur;
        });
        widget.onUpdated?.call(
          widget.attachment.copyWith(durationMs: dur.inMilliseconds),
        );
      }
    } catch (error) {
      debugPrint('Could not pre-fetch audio duration: $error');
    }
  }

  Future<void> _startRecording() async {
    try {
      final hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SensusSnackBar(content: Text('Microphone permission denied')),
        );
        widget.onDeleted();
        return;
      }

      _recordedChunks.clear();
      final stream = await _recorder.startStream(
        const RecordConfig(encoder: AudioEncoder.aacLc),
      );

      _recordSub = stream.listen((chunk) {
        _recordedChunks.add(chunk);
      });

      setState(() {
        _isRecording = true;
        _recordElapsedSeconds = 0;
      });

      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() {
          _recordElapsedSeconds++;
        });
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SensusSnackBar(content: Text('Could not start recording: $error')),
      );
      widget.onDeleted();
    }
  }

  Future<void> _stopRecording() async {
    _recordTimer?.cancel();
    try {
      await _recorder.stop();
      await _recordSub?.cancel();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SensusSnackBar(content: Text('Could not stop recording: $error')),
        );
      }
    }

    if (_recordedChunks.isEmpty) {
      setState(() {
        _isRecording = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SensusSnackBar(content: Text('Nothing was recorded')));
      }
      return;
    }

    final totalBytes = Uint8List.fromList(
      _recordedChunks.expand((chunk) => chunk).toList(),
    );

    final repo = VaultScope.maybeOf(context);
    final storer = widget.storeBlob ?? repo?.storeBlob;
    String blobId = widget.attachment.blobId;
    if (storer != null) {
      try {
        blobId = await storer(totalBytes, mimeType: 'audio/aac');
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SensusSnackBar(content: Text('Could not save audio: $error')),
          );
        }
        return;
      }
    }
    BlobCacheService().put(blobId, totalBytes);

    final durationMs = _recordElapsedSeconds * 1000;
    final updated = widget.attachment.copyWith(
      blobId: blobId,
      mimeType: 'audio/aac',
      durationMs: durationMs > 0 ? durationMs : 1000,
      sizeBytes: totalBytes.length,
    );

    setState(() {
      _isRecording = false;
      _totalDuration = Duration(milliseconds: updated.durationMs ?? 1000);
    });

    widget.onUpdated?.call(updated);
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _player.pause();
      if (!mounted) return;
      setState(() {
        _isPlaying = false;
      });
      return;
    }

    final bytes = await _getAudioBytes();
    if (bytes == null || bytes.isEmpty) return;

    try {
      final mime = _resolveAudioMime();
      await _player.play(BytesSource(bytes, mimeType: mime));
      if (!mounted) return;
      setState(() {
        _isPlaying = true;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SensusSnackBar(content: Text('Could not play audio: $error')),
      );
    }
  }

  Future<void> _seekToRatio(double ratio) async {
    if (_totalDuration <= Duration.zero) return;
    final targetMs = (_totalDuration.inMilliseconds * ratio).round();
    final target = Duration(milliseconds: targetMs);
    try {
      await _player.seek(target);
      if (!mounted) return;
      setState(() {
        _currentPosition = target;
      });
    } catch (error) {
      debugPrint('Seek failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    _nameController.updateSearchHighlight(
      query: widget.searchQuery ?? '',
      activeRange: widget.activeMatchRange,
      isTargetActive: widget.isTargetActive,
    );

    if (_isRecording) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
        child: Card.outlined(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SensusSpacing.lg,
              vertical: SensusSpacing.md,
            ),
            child: Row(
              children: [
                IconButton.filled(
                  icon: const Icon(Icons.stop_rounded),
                  tooltip: 'Stop and save',
                  onPressed: _stopRecording,
                ),
                const SizedBox(width: SensusSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          SizedBox.square(
                            dimension: SensusSpacing.sm,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: theme.colorScheme.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: SensusSpacing.sm),
                          Text(
                            'Recording audio',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SensusSpacing.sm),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: SensusSpacing.xs,
                        ),
                        child: LinearProgressIndicator(),
                      ),
                      const SizedBox(height: SensusSpacing.xs),
                      Text(
                        formatDuration(_recordElapsedSeconds),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SensusSpacing.xs),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Cancel',
                  onPressed: widget.onDeleted,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final totalSeconds = _totalDuration.inSeconds > 0
        ? _totalDuration.inSeconds
        : ((widget.attachment.durationMs ?? 1000) ~/ 1000);
    final curSeconds = _currentPosition.inSeconds.clamp(0, totalSeconds);
    final progress = totalSeconds > 0
        ? (curSeconds / totalSeconds).clamp(0.0, 1.0)
        : 0.0;

    final sizeInfo = widget.attachment.sizeBytes != null
        ? ' • ${formatFileSize(widget.attachment.sizeBytes!)}'
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
      child: Card.outlined(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SensusSpacing.lg,
            vertical: SensusSpacing.md,
          ),
          child: Row(
            children: [
              IconButton.filledTonal(
                icon: Icon(
                  _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                tooltip: _isPlaying ? 'Pause' : 'Play',
                onPressed: _togglePlay,
              ),
              const SizedBox(width: SensusSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _nameController,
                      focusNode: _nameFocusNode,
                      style: theme.textTheme.labelLarge,
                      maxLines: 1,
                      decoration: const InputDecoration.collapsed(
                        hintText: 'Audio',
                      ),
                      onChanged: _syncNameChange,
                      onSubmitted: (_) => _syncNameChange(),
                    ),
                    const SizedBox(height: SensusSpacing.sm),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragUpdate: (details) {
                            if (constraints.maxWidth > 0) {
                              final ratio =
                                  (details.localPosition.dx /
                                          constraints.maxWidth)
                                      .clamp(0.0, 1.0);
                              _seekToRatio(ratio);
                            }
                          },
                          onTapDown: (details) {
                            if (constraints.maxWidth > 0) {
                              final ratio =
                                  (details.localPosition.dx /
                                          constraints.maxWidth)
                                      .clamp(0.0, 1.0);
                              _seekToRatio(ratio);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: SensusSpacing.xs,
                            ),
                            child: LinearProgressIndicator(value: progress),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: SensusSpacing.xs),
                    Text(
                      '${formatDuration(curSeconds)} / ${formatDuration(totalSeconds)}$sizeInfo',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.showDeleteAction)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: 'Delete audio',
                  onPressed: widget.onDeleted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
