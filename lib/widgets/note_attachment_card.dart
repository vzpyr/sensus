import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../models/note_attachment.dart';
import '../utils/image_utils.dart';
import '../utils/media_utils.dart';
import 'note_audio_card.dart';
import 'note_image_attachment.dart';
import '../theme/sensus_tokens.dart';

class NoteAttachmentCard extends StatelessWidget {
  final NoteAttachment attachment;
  final ValueChanged<NoteAttachment>? onUpdated;
  final VoidCallback onDeleted;
  final bool showDeleteAction;
  final Color? backgroundColor;

  const NoteAttachmentCard({
    super.key,
    required this.attachment,
    this.onUpdated,
    required this.onDeleted,
    this.showDeleteAction = true,
    this.backgroundColor,
  });

  Future<void> _shareFile(BuildContext context) async {
    if (attachment.data.isEmpty) return;
    try {
      final comma = attachment.data.indexOf(',');
      final b64 = comma != -1
          ? attachment.data.substring(comma + 1)
          : attachment.data;
      final bytes = base64Decode(b64);
      final file = XFile.fromData(bytes, name: attachment.name);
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

    // If audio, render using the standardized audio card
    if (attachment.isAudio) {
      return NoteAudioCard(
        attachment: attachment,
        onUpdated: onUpdated,
        onDeleted: onDeleted,
        showDeleteAction: showDeleteAction,
      );
    }

    // Supported images and drawings render as image cards
    if (attachment.isImage) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
        child: Card.outlined(
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              SizedBox(
                width: double.infinity,
                child: NoteImageAttachment(
                  imageUrl: attachment.data,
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
                    tooltip: 'Remove',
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
                      child: Text(
                        attachment.name,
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
      );
    }

    // Remaining files render as file cards
    final fileIcon = fileIconForName(attachment.name);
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
          title: Text(
            attachment.name.isNotEmpty ? attachment.name : 'Attached file',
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
                  tooltip: 'Remove',
                  onPressed: onDeleted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
