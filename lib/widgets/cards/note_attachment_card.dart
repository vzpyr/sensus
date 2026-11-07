import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../../models/note_attachment.dart';
import '../../utils/file_name_sanitizer.dart';
import '../../utils/image_utils.dart' show attachmentImageCacheWidth;
import '../../utils/media_utils.dart';
import '../cards/note_audio_card.dart';
import '../cards/note_image_attachment.dart';
import 'note_video_card.dart';
import '../../theme/sensus_tokens.dart';
import '../../utils/search_highlight_helper.dart';

class NoteAttachmentCard extends StatefulWidget {
  static Future<bool> Function(String blobId)? defaultBlobDownloadedChecker;
  static Future<bool> Function(String blobId)? defaultBlobPinnedChecker;
  static Future<void> Function(String blobId, bool pinned)?
  defaultBlobPinSetter;
  static Future<void> Function(String blobId)? defaultBlobEvictor;

  final NoteAttachment attachment;
  final ValueChanged<NoteAttachment>? onUpdated;
  final VoidCallback onDeleted;
  final bool showDeleteAction;
  final Color? backgroundColor;
  final Future<Uint8List> Function(String blobId)? loadBlobBytes;
  final Future<String> Function(Uint8List bytes, {String? mimeType})? storeBlob;
  final Future<bool> Function(String blobId)? isBlobDownloaded;
  final Future<bool> Function(String blobId)? isBlobPinned;
  final Future<void> Function(String blobId, bool pinned)? onTogglePin;
  final Future<void> Function(String blobId)? onEvictBlob;
  final String? searchQuery;
  final TextRange? activeMatchRange;
  final bool isTargetActive;

  const NoteAttachmentCard({
    super.key,
    required this.attachment,
    this.onUpdated,
    required this.onDeleted,
    this.showDeleteAction = true,
    this.backgroundColor,
    this.loadBlobBytes,
    this.storeBlob,
    this.isBlobDownloaded,
    this.isBlobPinned,
    this.onTogglePin,
    this.onEvictBlob,
    this.searchQuery,
    this.activeMatchRange,
    this.isTargetActive = false,
  });

  @override
  State<NoteAttachmentCard> createState() => _NoteAttachmentCardState();
}

class _NoteAttachmentCardState extends State<NoteAttachmentCard> {
  bool _isDownloaded = true;
  bool _isPinned = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _checkBlobStatus();
  }

  @override
  void didUpdateWidget(covariant NoteAttachmentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attachment.blobId != widget.attachment.blobId) {
      _checkBlobStatus();
    }
  }

  Future<void> _checkBlobStatus() async {
    final blobId = widget.attachment.blobId;
    if (blobId.isEmpty) return;
    final downloadChecker =
        widget.isBlobDownloaded ??
        NoteAttachmentCard.defaultBlobDownloadedChecker;
    final pinChecker =
        widget.isBlobPinned ?? NoteAttachmentCard.defaultBlobPinnedChecker;

    if (downloadChecker != null) {
      final downloaded = await downloadChecker(blobId);
      if (mounted) setState(() => _isDownloaded = downloaded);
    }
    if (pinChecker != null) {
      final pinned = await pinChecker(blobId);
      if (mounted) setState(() => _isPinned = pinned);
    }
  }

  Future<void> _downloadFile() async {
    final blobId = widget.attachment.blobId;
    if (blobId.isEmpty) return;
    final loader =
        widget.loadBlobBytes ?? NoteImageAttachment.defaultBlobLoader;
    if (loader == null) return;
    setState(() => _isDownloading = true);
    try {
      await loader(blobId);
      if (!mounted) return;
      setState(() {
        _isDownloaded = true;
        _isDownloading = false;
      });
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('File downloaded')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _isDownloading = false);
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not download file: $error')),
      );
    }
  }

  Future<void> _togglePin() async {
    final blobId = widget.attachment.blobId;
    if (blobId.isEmpty) return;
    final pinSetter =
        widget.onTogglePin ?? NoteAttachmentCard.defaultBlobPinSetter;
    if (pinSetter == null) return;
    final newPinned = !_isPinned;
    await pinSetter(blobId, newPinned);
    if (!mounted) return;
    setState(() => _isPinned = newPinned);
  }

  Future<void> _evictDownload() async {
    final blobId = widget.attachment.blobId;
    if (blobId.isEmpty) return;
    final evictor = widget.onEvictBlob ?? NoteAttachmentCard.defaultBlobEvictor;
    if (evictor == null) return;
    await evictor(blobId);
    if (!mounted) return;
    setState(() {
      _isDownloaded = false;
      _isPinned = false;
    });
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Removed local download')));
  }

  Future<void> _shareFile(BuildContext context) async {
    if (widget.attachment.blobId.isEmpty) return;
    try {
      final loader =
          widget.loadBlobBytes ?? NoteImageAttachment.defaultBlobLoader;
      if (loader == null) return;
      final bytes = await loader(widget.attachment.blobId);
      final file = XFile.fromData(
        bytes,
        name: sanitizeFileNameWithExtension(
          widget.attachment.name,
          extensionFallbackForMime(
            widget.attachment.mimeType,
            isAudio: widget.attachment.isAudio,
            isImage: widget.attachment.isImage,
          ),
        ),
        mimeType: widget.attachment.mimeType,
      );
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
          SnackBar(content: Text('Could not export file: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.attachment.isAudio) {
      return NoteAudioCard(
        attachment: widget.attachment,
        onUpdated: widget.onUpdated,
        onDeleted: widget.onDeleted,
        showDeleteAction: widget.showDeleteAction,
        storeBlob: widget.storeBlob,
        loadBlobBytes: widget.loadBlobBytes,
      );
    }

    const maxVideoBytes = 100 * 1024 * 1024;
    if (widget.attachment.isVideo &&
        (widget.attachment.sizeBytes ?? 0) <= maxVideoBytes) {
      return NoteVideoCard(
        attachment: widget.attachment,
        onUpdated: widget.onUpdated,
        onDeleted: widget.onDeleted,
        showDeleteAction: widget.showDeleteAction,
        loadBlobBytes: widget.loadBlobBytes,
        searchQuery: widget.searchQuery,
        activeMatchRange: widget.activeMatchRange,
        isTargetActive: widget.isTargetActive,
      );
    }

    if (widget.attachment.isImage) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
        child: Card.outlined(
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxBound = (constraints.maxWidth - SensusSpacing.xxl).clamp(
                0.0,
                double.infinity,
              );
              final maxLabelWidth = (constraints.maxWidth * 0.7).clamp(
                0.0,
                maxBound,
              );

              return Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: NoteImageAttachment(
                      blobId: widget.attachment.blobId,
                      loadBlobBytes: widget.loadBlobBytes,
                      fit: BoxFit.fitWidth,
                      cacheWidth: attachmentImageCacheWidth,
                    ),
                  ),
                  if (widget.showDeleteAction)
                    Positioned(
                      top: SensusSpacing.sm,
                      right: SensusSpacing.sm,
                      child: IconButton.filledTonal(
                        icon: const Icon(Icons.delete_outline_rounded),
                        tooltip: 'Delete image',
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
                ],
              );
            },
          ),
        ),
      );
    }

    final fileIcon = fileIconForMime(
      widget.attachment.mimeType,
      name: widget.attachment.name,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
      child: Card.outlined(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () {
            if (_isDownloaded) {
              _shareFile(context);
            } else if (!_isDownloading) {
              _downloadFile();
            }
          },
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(fileIcon, color: theme.colorScheme.onPrimaryContainer),
          ),
          title: SearchHighlightedText(
            text: widget.attachment.name.isNotEmpty
                ? widget.attachment.name
                : 'Attached file',
            searchQuery: widget.searchQuery ?? '',
            activeRange: widget.activeMatchRange,
            isTargetActive: widget.isTargetActive,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: widget.attachment.sizeBytes != null
              ? Text(formatFileSize(widget.attachment.sizeBytes!))
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!_isDownloaded)
                IconButton(
                  icon: _isDownloading
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.cloud_download_outlined),
                  tooltip: 'Download file',
                  onPressed: _isDownloading ? null : _downloadFile,
                )
              else ...[
                IconButton(
                  icon: const Icon(Icons.download_rounded),
                  tooltip: 'Export file',
                  onPressed: () => _shareFile(context),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  tooltip: 'More options',
                  onSelected: (action) {
                    if (action == 'pin') {
                      _togglePin();
                    } else if (action == 'evict') {
                      _evictDownload();
                    }
                  },
                  itemBuilder: (context) => [
                    CheckedPopupMenuItem<String>(
                      value: 'pin',
                      checked: _isPinned,
                      child: const Text('Keep on this device'),
                    ),
                    if (!_isPinned)
                      const PopupMenuItem<String>(
                        value: 'evict',
                        child: Text('Remove local download'),
                      ),
                  ],
                ),
              ],
              if (widget.showDeleteAction)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: 'Delete file',
                  onPressed: widget.onDeleted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
