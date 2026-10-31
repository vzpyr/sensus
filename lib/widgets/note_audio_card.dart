import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../models/note_attachment.dart';
import '../utils/media_utils.dart';
import '../theme/sensus_tokens.dart';

class NoteAudioCard extends StatefulWidget {
  final NoteAttachment attachment;
  final ValueChanged<NoteAttachment>? onUpdated;
  final VoidCallback onDeleted;
  final bool showDeleteAction;

  const NoteAudioCard({
    super.key,
    required this.attachment,
    this.onUpdated,
    required this.onDeleted,
    this.showDeleteAction = true,
  });

  @override
  State<NoteAudioCard> createState() => _NoteAudioCardState();
}

typedef NoteAudioRecorderCard = NoteAudioCard;

class _NoteAudioCardState extends State<NoteAudioCard> {
  late final AudioRecorder _recorder;
  late final AudioPlayer _player;

  bool _isRecording = false;
  int _recordElapsedSeconds = 0;
  Timer? _recordTimer;
  final List<Uint8List> _recordedChunks = [];
  StreamSubscription<Uint8List>? _recordSub;

  bool _isPlaying = false;
  Duration _currentPosition = SensusMotion.instant;
  Duration _totalDuration = SensusMotion.instant;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<void>? _completeSub;

  @override
  void initState() {
    super.initState();
    _recorder = AudioRecorder();
    _player = AudioPlayer();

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
        _currentPosition = SensusMotion.instant;
      });
    });

    if (widget.attachment.data.isEmpty) {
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
  void dispose() {
    _recordTimer?.cancel();
    _recordSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _completeSub?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Uint8List? _getAudioBytes() {
    final raw = widget.attachment.data;
    if (raw.isEmpty) return null;
    try {
      final comma = raw.indexOf(',');
      final b64 = comma != -1 ? raw.substring(comma + 1) : raw;
      return base64Decode(b64);
    } catch (e) {
      debugPrint('Failed to decode audio base64: $e');
      return null;
    }
  }

  String? _resolveAudioMime() {
    final raw = widget.attachment.data;
    if (raw.startsWith('data:')) {
      final semicolon = raw.indexOf(';');
      if (semicolon > 5) {
        return raw.substring(5, semicolon);
      }
    }
    final detected = detectMimeType(name: widget.attachment.name);
    return detected.startsWith('audio/') ? detected : null;
  }

  Future<void> _initSourceDuration() async {
    final bytes = _getAudioBytes();
    if (bytes == null || bytes.isEmpty) return;
    try {
      final mime = _resolveAudioMime();
      await _player.setSource(BytesSource(bytes, mimeType: mime));
      final dur = await _player.getDuration();
      if (dur != null && dur > SensusMotion.instant && mounted) {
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
          const SnackBar(content: Text('Microphone permission denied')),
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
        SnackBar(content: Text('Could not start recording: $error')),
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
          SnackBar(content: Text('Could not stop recording: $error')),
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
        ).showSnackBar(const SnackBar(content: Text('Nothing was recorded')));
      }
      return;
    }

    final totalBytes = Uint8List.fromList(
      _recordedChunks.expand((chunk) => chunk).toList(),
    );
    final durationMs = _recordElapsedSeconds * 1000;
    final updated = widget.attachment.copyWith(
      data: 'data:audio/aac;base64,${base64Encode(totalBytes)}',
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

    final bytes = _getAudioBytes();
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
        SnackBar(content: Text('Could not play audio: $error')),
      );
    }
  }

  Future<void> _seekToRatio(double ratio) async {
    if (_totalDuration <= SensusMotion.instant) return;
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

  Future<void> _shareAudio(BuildContext context) async {
    final bytes = _getAudioBytes();
    if (bytes == null || bytes.isEmpty) return;
    try {
      final mime = _resolveAudioMime();
      var name = widget.attachment.name.trim();
      if (name.isEmpty) {
        name = mime?.contains('aac') == true ? 'recording.m4a' : 'audio.mp3';
      }
      final file = XFile.fromData(bytes, name: name);
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      await SharePlatform.instance.share(
        ShareParams(files: [file], sharePositionOrigin: origin),
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export audio: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isRecording) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
        child: Card.outlined(
          color: theme.colorScheme.errorContainer.withValues(alpha: SensusOpacity.light),
          shape: RoundedRectangleBorder(
            borderRadius: SensusShapes.cardRadius,
            side: BorderSide(color: theme.colorScheme.error),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SensusSpacing.lg, vertical: SensusSpacing.md),
            child: Row(
              children: [
                Container(
                  width: SensusMetrics.recordingIndicatorSize,
                  height: SensusMetrics.recordingIndicatorSize,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: SensusSpacing.md),
                Text(
                  'Recording... ${formatDuration(_recordElapsedSeconds)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  icon: const Icon(Icons.stop_rounded),
                  tooltip: 'Stop & Save',
                  onPressed: _stopRecording,
                ),
                const SizedBox(width: SensusSpacing.xs),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: SensusIconSizes.compact),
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
        ? (curSeconds / totalSeconds).clamp(SensusOpacity.transparent, SensusOpacity.opaque)
        : SensusOpacity.transparent;

    final title = widget.attachment.name.isNotEmpty
        ? widget.attachment.name
        : 'Audio note';

    final sizeInfo = widget.attachment.sizeBytes != null
        ? ' • ${formatFileSize(widget.attachment.sizeBytes!)}'
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
      child: Card.outlined(
        color: theme.colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SensusSpacing.lg, vertical: SensusSpacing.md),
          child: Row(
            children: [
              IconButton.filledTonal(
                icon: Icon(
                  _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                onPressed: _togglePlay,
              ),
              const SizedBox(width: SensusSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: SensusSpacing.sm),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragUpdate: (details) {
                            if (constraints.maxWidth > 0) {
                              final ratio = (details.localPosition.dx /
                                      constraints.maxWidth)
                                  .clamp(SensusOpacity.transparent, SensusOpacity.opaque);
                              _seekToRatio(ratio);
                            }
                          },
                          onTapDown: (details) {
                            if (constraints.maxWidth > 0) {
                              final ratio = (details.localPosition.dx /
                                      constraints.maxWidth)
                                  .clamp(SensusOpacity.transparent, SensusOpacity.opaque);
                              _seekToRatio(ratio);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(SensusSpacing.xxs),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: SensusSpacing.xs,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: SensusSpacing.xxs),
                    Text(
                      '${formatDuration(curSeconds)} / ${formatDuration(totalSeconds)}$sizeInfo',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.download_rounded,
                  size: SensusIconSizes.standard,
                ),
                tooltip: 'Export audio',
                color: theme.colorScheme.outline,
                onPressed: () => _shareAudio(context),
              ),
              if (widget.showDeleteAction)
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: SensusIconSizes.standard,
                  ),
                  color: theme.colorScheme.outline,
                  onPressed: widget.onDeleted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
