import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../models/note_attachment.dart';
import '../theme/sensus_icons.dart';
import '../theme/sensus_shapes.dart';
import 'note_image_attachment.dart';

class NoteAttachmentCard extends StatelessWidget {
  final NoteAttachment attachment;
  final VoidCallback onDeleted;
  final bool showDeleteAction;

  const NoteAttachmentCard({
    super.key,
    required this.attachment,
    required this.onDeleted,
    this.showDeleteAction = true,
  });

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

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

    if (attachment.type == AttachmentType.drawing ||
        attachment.type == AttachmentType.media) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Card.outlined(
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              NoteImageAttachment(
                imageUrl: attachment.data,
                fit: BoxFit.fitWidth,
                width: double.infinity,
                cacheWidth: 800,
              ),
              if (showDeleteAction)
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filledTonal(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: SensusIconSizes.compact,
                    ),
                    tooltip: 'Remove',
                    onPressed: onDeleted,
                  ),
                ),
              if (attachment.name.isNotEmpty)
                Positioned(
                  bottom: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.inverseSurface.withValues(
                        alpha: 0.9,
                      ),
                      borderRadius: SensusShapes.cardRadius,
                    ),
                    child: Text(
                      attachment.name,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onInverseSurface,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Card.outlined(
        color: theme.colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () => _shareFile(context),
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.attach_file_rounded,
              color: theme.colorScheme.onPrimaryContainer,
              size: SensusIconSizes.standard,
            ),
          ),
          title: Text(
            attachment.name.isNotEmpty ? attachment.name : 'Attached file',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: attachment.sizeBytes != null
              ? Text(_formatFileSize(attachment.sizeBytes!))
              : null,
          trailing: IconButton(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Export file',
            onPressed: () => _shareFile(context),
          ),
        ),
      ),
    );
  }
}
