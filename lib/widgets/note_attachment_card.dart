import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../models/note_attachment.dart';
import '../utils/file_name_sanitizer.dart';
import '../utils/image_utils.dart' show attachmentImageCacheWidth;
import '../utils/media_utils.dart';
import 'note_audio_card.dart';
import 'note_image_attachment.dart';
import 'note_video_card.dart';
import '../theme/sensus_tokens.dart';
import '../utils/search_highlight_helper.dart';

class NoteAttachmentCard extends StatelessWidget {
  final NoteAttachment attachment;
  final ValueChanged<NoteAttachment>? onUpdated;
  final VoidCallback onDeleted;
  final bool showDeleteAction;
  final Color? backgroundColor;
  final Future<Uint8List> Function(String blobId)? loadBlobBytes;
  final Future<String> Function(Uint8List bytes, {String? mimeType})? storeBlob;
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
    this.searchQuery,
    this.activeMatchRange,
    this.isTargetActive = false,
  });

  Future<void> _shareFile(BuildContext context) async {
    if (attachment.blobId.isEmpty) return;
    try {
      final loader = loadBlobBytes ?? NoteImageAttachment.defaultBlobLoader;
      if (loader == null) return;
      final bytes = await loader(attachment.blobId);
      final file = XFile.fromData(
        bytes,
        name: sanitizeFileNameWithExtension(
          attachment.name,
          extensionFallbackForMime(
            attachment.mimeType,
            isAudio: attachment.isAudio,
            isImage: attachment.isImage,
          ),
        ),
        mimeType: attachment.mimeType,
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

    if (attachment.isAudio) {
      return NoteAudioCard(
        attachment: attachment,
        onUpdated: onUpdated,
        onDeleted: onDeleted,
        showDeleteAction: showDeleteAction,
        storeBlob: storeBlob,
        loadBlobBytes: loadBlobBytes,
      );
    }

    const maxVideoBytes = 100 * 1024 * 1024;
    if (attachment.isVideo && (attachment.sizeBytes ?? 0) <= maxVideoBytes) {
      return NoteVideoCard(
        attachment: attachment,
        onUpdated: onUpdated,
        onDeleted: onDeleted,
        showDeleteAction: showDeleteAction,
        loadBlobBytes: loadBlobBytes,
        searchQuery: searchQuery,
        activeMatchRange: activeMatchRange,
        isTargetActive: isTargetActive,
      );
    }

    if (attachment.isImage) {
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
                      blobId: attachment.blobId,
                      loadBlobBytes: loadBlobBytes,
                      fit: BoxFit.fitWidth,
                      cacheWidth: attachmentImageCacheWidth,
                    ),
                  ),
                  if (showDeleteAction)
                    Positioned(
                      top: SensusSpacing.sm,
                      right: SensusSpacing.sm,
                      child: IconButton.filledTonal(
                        icon: const Icon(Icons.delete_outline_rounded),
                        tooltip: 'Delete image',
                        onPressed: onDeleted,
                      ),
                    ),
                  if (attachment.name.isNotEmpty)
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
                              text: attachment.name,
                              searchQuery: searchQuery ?? '',
                              activeRange: activeMatchRange,
                              isTargetActive: isTargetActive,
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
      attachment.mimeType,
      name: attachment.name,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
      child: Card.outlined(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () => _shareFile(context),
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(fileIcon, color: theme.colorScheme.onPrimaryContainer),
          ),
          title: SearchHighlightedText(
            text: attachment.name.isNotEmpty
                ? attachment.name
                : 'Attached file',
            searchQuery: searchQuery ?? '',
            activeRange: activeMatchRange,
            isTargetActive: isTargetActive,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: attachment.sizeBytes != null
              ? Text(formatFileSize(attachment.sizeBytes!))
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.download_rounded),
                tooltip: 'Export file',
                onPressed: () => _shareFile(context),
              ),
              if (showDeleteAction)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: 'Delete file',
                  onPressed: onDeleted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
