import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../theme/sensus_metrics.dart';

import 'package:record/record.dart';

import '../models/note_attachment.dart';
import '../theme/sensus_icons.dart';
import '../theme/sensus_shapes.dart';

class NoteAudioRecorderCard extends StatefulWidget {
  final NoteAttachment attachment;
  final ValueChanged<NoteAttachment>? onUpdated;
  final VoidCallback onDeleted;
  final bool showDeleteAction;

  const NoteAudioRecorderCard({
    super.key,
    required this.attachment,
    this.onUpdated,
    required this.onDeleted,
    this.showDeleteAction = true,
  });

  @override
  State<NoteAudioRecorderCard> createState() => _NoteAudioRecorderCardState();
}

class _NoteAudioRecorderCardState extends State<NoteAudioRecorderCard> {
  late final AudioRecorder _recorder;
  late final AudioPlayer _player;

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
    });

    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _isPlaying = false;
        _currentPosition = Duration.zero;
      });
    });

    if (widget.attachment.data.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startRecording();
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

    final raw = widget.attachment.data;
    if (raw.isEmpty) return;

    try {
      final comma = raw.indexOf(',');
      final bytes = base64Decode(comma != -1 ? raw.substring(comma + 1) : raw);
      if (bytes.isEmpty) return;
      await _player.play(BytesSource(bytes, mimeType: 'audio/aac'));
      if (!mounted) return;
      setState(() {
        _isPlaying = true;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not play recording: $error')),
      );
    }
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isRecording) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Card.outlined(
          color: theme.colorScheme.errorContainer.withValues(alpha: 0.25),
          shape: RoundedRectangleBorder(
            borderRadius: SensusShapes.cardRadius,
            side: BorderSide(color: theme.colorScheme.error),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                const SizedBox(width: 12),
                Text(
                  'Recording... ${_formatDuration(_recordElapsedSeconds)}',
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
                const SizedBox(width: 4),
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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Card.outlined(
        color: theme.colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              IconButton.filledTonal(
                icon: Icon(
                  _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                onPressed: _togglePlay,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.attachment.name.isNotEmpty
                          ? widget.attachment.name
                          : 'Audio note',
                      style: theme.textTheme.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: progress),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatDuration(curSeconds)} / ${_formatDuration(totalSeconds)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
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
