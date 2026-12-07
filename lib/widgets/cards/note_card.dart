import 'package:flutter/material.dart';

import '../../models/note.dart';
import '../../models/note_block.dart';
import '../../models/note_code_block.dart';
import '../../models/note_color_presets.dart';
import '../../services/link_preview_service.dart';
import '../../utils/code_languages.dart';
import '../../utils/image_utils.dart';
import '../../utils/markdown_formatter.dart';
import '../editor/note_drawing_canvas.dart';
import '../cards/note_image_attachment.dart';
import '../../theme/sensus_tokens.dart';

class NoteCard extends StatelessWidget {
  final Note note;
  final bool isSelected;
  final bool isSelectionMode;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const NoteCard({
    super.key,
    required this.note,
    this.isSelected = false,
    this.isSelectionMode = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasTitle = note.title.trim().isNotEmpty;
    final hasLabels = note.labels.isNotEmpty;
    final hasDirectBanner =
        note.imageBlobId != null && note.imageBlobId!.trim().isNotEmpty;

    final noteColor = NoteColorPresets.resolveColor(
      note.colorValue,
      theme.brightness,
    );
    final cardColor = noteColor ?? theme.colorScheme.surfaceContainerLow;

    final previewWidgets = <Widget>[];
    final remainingBadges = <Widget>[];

    int textBudget = hasDirectBanner ? 3 : 5;
    int checklistBudget = hasDirectBanner ? 3 : 4;
    int visualItemBudget = hasDirectBanner ? 0 : 1;

    for (final block in note.blocks) {
      switch (block.content) {
        case TextBlockContent(:final text, :final linkPreviews):
          if (text.trim().isNotEmpty && textBudget > 0) {
            final lines = text
                .trim()
                .split('\n')
                .where((line) => line.trim().isNotEmpty)
                .toList();
            if (lines.isNotEmpty) {
              final takeCount = lines.length.clamp(1, textBudget);
              textBudget -= takeCount;
              final snippet = lines.take(takeCount).join('\n');
              previewWidgets.add(
                Text.rich(
                  MarkdownFormatter.buildPreviewSpans(
                    snippet,
                    theme,
                    theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  maxLines: takeCount,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }
          }
          if (LinkPreviewService.previewsEnabled.value) {
            for (final preview in linkPreviews) {
              if (preview.isDismissed) continue;
              final host = Uri.tryParse(preview.url)?.host ?? preview.url;
              remainingBadges.add(
                Chip(
                  avatar: const Icon(Icons.link_rounded),
                  label: Text(host, style: theme.textTheme.labelSmall),
                ),
              );
            }
          }

        case ChecklistBlockContent(:final items):
          if (items.isNotEmpty && checklistBudget > 0) {
            final visibleItems = items.take(checklistBudget).toList();
            checklistBudget -= visibleItems.length;
            final checklistWidgets = <Widget>[];
            for (var i = 0; i < visibleItems.length; i++) {
              if (i > 0) {
                checklistWidgets.add(const SizedBox(height: SensusSpacing.xs));
              }
              final item = visibleItems[i];
              checklistWidgets.add(
                Row(
                  children: [
                    Icon(
                      item.isChecked
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      color: item.isChecked
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                    ),
                    const SizedBox(width: SensusSpacing.sm),
                    Expanded(
                      child: Text(
                        item.text.isEmpty ? 'List item' : item.text,
                        style: theme.textTheme.bodySmall?.copyWith(
                          decoration: item.isChecked
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color: item.isChecked
                              ? theme.colorScheme.outline
                              : theme.colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }
            if (items.length > visibleItems.length) {
              checklistWidgets.add(const SizedBox(height: SensusSpacing.xs));
              checklistWidgets.add(
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '+ ${items.length - visibleItems.length} more',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              );
            }
            previewWidgets.add(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: checklistWidgets,
              ),
            );
          }

        case DrawingBlockContent(:final drawing):
          if (drawing.strokes.isNotEmpty) {
            if (visualItemBudget > 0) {
              visualItemBudget--;
              previewWidgets.add(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240.0),
                  child: DrawingPreviewWidget(drawing: drawing),
                ),
              );
            } else {
              remainingBadges.add(
                Chip(
                  avatar: const Icon(Icons.brush_outlined),
                  label: Text('Drawing', style: theme.textTheme.labelSmall),
                ),
              );
            }
          }

        case TableBlockContent():
          remainingBadges.add(
            Chip(
              avatar: const Icon(Icons.table_chart_outlined),
              label: Text('Table', style: theme.textTheme.labelSmall),
            ),
          );

        case CodeBlockContent(:final codeBlock):
          remainingBadges.add(
            Chip(
              avatar: const Icon(Icons.code_rounded),
              label: Text(
                codeBlock.language != NoteCodeBlock.defaultLanguage
                    ? CodeLanguages.labelFor(codeBlock.language)
                    : 'Code block',
                style: theme.textTheme.labelSmall,
              ),
            ),
          );

        case AttachmentBlockContent(:final attachment):
          if (attachment.isImage) {
            if (visualItemBudget > 0) {
              visualItemBudget--;
              previewWidgets.add(
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240.0),
                    child: SizedBox(
                      width: double.infinity,
                      child: NoteImageAttachment(
                        blobId: attachment.blobId,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        cacheWidth: imagePreviewCacheWidth,
                      ),
                    ),
                  ),
                ),
              );
            } else {
              remainingBadges.add(
                Chip(
                  avatar: const Icon(Icons.image_outlined),
                  label: Text(
                    attachment.name.isNotEmpty ? attachment.name : 'Image',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              );
            }
          } else if (attachment.isAudio) {
            remainingBadges.add(
              Chip(
                avatar: const Icon(Icons.graphic_eq_rounded),
                label: Text(
                  attachment.name.isNotEmpty ? attachment.name : 'Audio',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            );
          } else if (attachment.isVideo) {
            remainingBadges.add(
              Chip(
                avatar: const Icon(Icons.videocam_outlined),
                label: Text(
                  attachment.name.isNotEmpty ? attachment.name : 'Video',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            );
          } else {
            remainingBadges.add(
              Chip(
                avatar: const Icon(Icons.attach_file_rounded),
                label: Text(
                  attachment.name.isNotEmpty ? attachment.name : 'File',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            );
          }
      }
    }

    final sections = <Widget>[];

    if (isSelectionMode || hasLabels) {
      sections.add(
        Row(
          children: [
            if (isSelectionMode)
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
              )
            else
              const Spacer(),
            if (hasLabels)
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Badge(
                    backgroundColor: theme.colorScheme.secondaryContainer,
                    textColor: theme.colorScheme.onSecondaryContainer,
                    label: Text(
                      note.labels.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (hasTitle) {
      sections.add(
        Text(
          note.title,
          style: theme.textTheme.titleMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    sections.addAll(previewWidgets);

    if (remainingBadges.isNotEmpty) {
      const int maxBadges = 3;
      final displayedBadges = remainingBadges.length > maxBadges
          ? [
              ...remainingBadges.take(maxBadges - 1),
              Chip(
                label: Text(
                  '+ ${remainingBadges.length - (maxBadges - 1)} more',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ]
          : remainingBadges;
      sections.add(
        Wrap(
          spacing: SensusSpacing.xs,
          runSpacing: SensusSpacing.xs,
          children: displayedBadges,
        ),
      );
    }

    return Card(
      color: cardColor,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          children: [
            SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasDirectBanner)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: NoteImageAttachment(
                          blobId: note.imageBlobId!,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          cacheWidth: imagePreviewCacheWidth,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(SensusSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < sections.length; i++) ...[
                          if (i > 0) const SizedBox(height: SensusSpacing.sm),
                          sections[i],
                        ],
                      ],
                    ),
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
