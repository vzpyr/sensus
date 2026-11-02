import 'package:flutter/material.dart';

import '../models/note.dart';
import '../models/note_block.dart';
import '../models/note_color_presets.dart';
import '../utils/image_utils.dart';
import '../utils/markdown_formatter.dart';
import 'note_drawing_canvas.dart';
import 'note_image_attachment.dart';
import '../theme/sensus_tokens.dart';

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
        note.imageUrl != null && note.imageUrl!.trim().isNotEmpty;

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
      switch (block.type) {
        case NoteBlockType.text:
          if (block.text.trim().isNotEmpty && textBudget > 0) {
            final lines = block.text.trim().split('\n');
            final takeCount = lines.length.clamp(1, textBudget);
            textBudget -= takeCount;
            final snippet = lines.take(takeCount).join('\n');
            previewWidgets.add(
              Padding(
                padding: const EdgeInsets.only(bottom: SensusSpacing.xs),
                child: Text.rich(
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
              ),
            );
          }
          if (block.linkPreview != null && !block.linkPreview!.isDismissed) {
            final lp = block.linkPreview!;
            final host = Uri.tryParse(lp.url)?.host ?? lp.url;
            if (visualItemBudget > 0) {
              visualItemBudget--;
              previewWidgets.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: SensusSpacing.xs),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    color: theme.colorScheme.surfaceContainerLow,
                    child: Padding(
                      padding: const EdgeInsets.all(SensusSpacing.sm),
                      child: Row(
                        children: [
                          const Icon(Icons.link_rounded),
                          const SizedBox(width: SensusSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  host,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  lp.title,
                                  style: theme.textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            } else {
              remainingBadges.add(
                Chip(
                  avatar: const Icon(Icons.link_rounded),
                  label: Text(host, style: theme.textTheme.labelSmall),
                ),
              );
            }
          }
          break;

        case NoteBlockType.checklist:
          if (block.checklist.isNotEmpty && checklistBudget > 0) {
            final items = block.checklist.take(checklistBudget).toList();
            checklistBudget -= items.length;
            previewWidgets.add(
              Padding(
                padding: const EdgeInsets.only(bottom: SensusSpacing.xs),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: SensusSpacing.xs,
                        ),
                        child: Row(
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
                      ),
                    ),
                    if (block.checklist.length > items.length)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '+ ${block.checklist.length - items.length} more',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }
          break;

        case NoteBlockType.drawing:
          if (block.drawing != null && block.drawing!.strokes.isNotEmpty) {
            if (visualItemBudget > 0) {
              visualItemBudget--;
              previewWidgets.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: SensusSpacing.sm),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240.0),
                    child: DrawingPreviewWidget(drawing: block.drawing!),
                  ),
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
          break;

        case NoteBlockType.table:
          remainingBadges.add(
            Chip(
              avatar: const Icon(Icons.table_chart_outlined),
              label: Text('Table', style: theme.textTheme.labelSmall),
            ),
          );
          break;

        case NoteBlockType.attachment:
          final att = block.attachment;
          if (att == null) break;
          if (att.isImage) {
            if (visualItemBudget > 0) {
              visualItemBudget--;
              previewWidgets.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: SensusSpacing.sm),
                  child: Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: NoteImageAttachment(
                          imageUrl: att.data,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          cacheWidth: imagePreviewCacheWidth,
                        ),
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
                    att.name.isNotEmpty ? att.name : 'Image',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              );
            }
          } else if (att.isAudio) {
            remainingBadges.add(
              Chip(
                avatar: const Icon(Icons.graphic_eq_rounded),
                label: Text(
                  att.name.isNotEmpty ? att.name : 'Audio',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            );
          } else {
            remainingBadges.add(
              Chip(
                avatar: const Icon(Icons.attach_file_rounded),
                label: Text(
                  att.name.isNotEmpty ? att.name : 'File',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            );
          }
          break;
      }
    }

    final isEmptyNote =
        !hasTitle &&
        !hasDirectBanner &&
        previewWidgets.isEmpty &&
        remainingBadges.isEmpty;

    return Card(
      margin: EdgeInsets.zero,
      color: cardColor,
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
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
                            imageUrl: note.imageUrl!,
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
                          if (isSelectionMode || hasLabels)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: SensusSpacing.sm,
                              ),
                              child: Row(
                                children: [
                                  if (isSelectionMode)
                                    Icon(
                                      isSelected
                                          ? Icons.check_circle_rounded
                                          : Icons
                                                .radio_button_unchecked_rounded,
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
                                          backgroundColor: theme
                                              .colorScheme
                                              .secondaryContainer,
                                          textColor: theme
                                              .colorScheme
                                              .onSecondaryContainer,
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
                            ),
                          if (hasTitle)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: previewWidgets.isNotEmpty
                                    ? SensusSpacing.sm
                                    : 0,
                              ),
                              child: Text(
                                note.title,
                                style: theme.textTheme.titleMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ...previewWidgets,
                          if (remainingBadges.isNotEmpty) ...[
                            const SizedBox(height: SensusSpacing.xs),
                            Builder(
                              builder: (context) {
                                const int maxBadges = 3;
                                final displayedBadges =
                                    remainingBadges.length > maxBadges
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
                                return Wrap(
                                  spacing: SensusSpacing.xs,
                                  runSpacing: SensusSpacing.xs,
                                  children: displayedBadges,
                                );
                              },
                            ),
                          ],
                          if (isEmptyNote)
                            Text(
                              'Empty note',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: theme.colorScheme.outline,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
