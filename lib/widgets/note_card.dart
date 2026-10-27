import 'package:flutter/material.dart';

import '../theme/sensus_metrics.dart';

import '../models/note.dart';
import '../models/note_attachment.dart';
import '../models/note_color_presets.dart';
import '../theme/sensus_icons.dart';
import '../theme/sensus_layout.dart';
import '../theme/sensus_shapes.dart';
import '../utils/markdown_formatter.dart';
import 'note_drawing_canvas.dart';
import 'note_image_attachment.dart';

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
    final hasContent = note.content.trim().isNotEmpty;
    final hasLabels = note.labels.isNotEmpty;
    final hasDirectImage =
        note.imageUrl != null && note.imageUrl!.trim().isNotEmpty;
    final mediaAttachment = note.attachments
        .where(
          (a) =>
              a.type == AttachmentType.drawing ||
              a.isImage,
        )
        .firstOrNull;
    final bannerImage = hasDirectImage ? note.imageUrl : mediaAttachment?.data;
    final hasImage = bannerImage != null && bannerImage.trim().isNotEmpty;

    final noteColor = NoteColorPresets.resolveColor(
      note.colorValue,
      theme.brightness,
    );
    final defaultColor =
        noteColor ??
        (theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow);
    final selectedColor = theme.colorScheme.primaryContainer.withValues(
      alpha: 0.35,
    );
    final defaultBorderColor = theme.colorScheme.outlineVariant.withValues(
      alpha: 0.5,
    );
    final selectedBorderColor = theme.colorScheme.primary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.fastOutSlowIn,
      decoration: BoxDecoration(
        color: isSelected ? selectedColor : defaultColor,
        borderRadius: SensusShapes.cardRadius,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: SensusShapes.cardRadius,
        border: Border.all(
          color: isSelected ? selectedBorderColor : defaultBorderColor,
          width: isSelected ? 2.0 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: SensusShapes.cardRadius,
          child: Stack(
            children: [
              SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasImage)
                      NoteImageAttachment(
                        imageUrl: bannerImage,
                        fit: BoxFit.fitWidth,
                        width: double.infinity,
                        cacheWidth: 600,
                      ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasTitle)
                            Padding(
                              padding: EdgeInsets.only(
                                right:
                                    (isSelectionMode ? 24.0 : 0.0) +
                                    (hasLabels ? 48.0 : 0.0),
                              ),
                              child: Text(
                                note.title,
                                style: theme.textTheme.titleMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          if (hasTitle &&
                              (hasContent || note.checklist.isNotEmpty))
                            const SizedBox(height: 8),
                          if (note.checklist.isNotEmpty) ...[
                            ...note.checklist
                                .take(4)
                                .map(
                                  (item) => Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 2.0,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          item.isChecked
                                              ? Icons.check_box_rounded
                                              : Icons
                                                    .check_box_outline_blank_rounded,
                                          size: SensusIconSizes.compact,
                                          color: item.isChecked
                                              ? theme.colorScheme.primary
                                              : theme.colorScheme.outline,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            item.text.isEmpty
                                                ? 'List item'
                                                : item.text,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  decoration: item.isChecked
                                                      ? TextDecoration
                                                            .lineThrough
                                                      : TextDecoration.none,
                                                  color: item.isChecked
                                                      ? theme
                                                            .colorScheme
                                                            .outline
                                                      : theme
                                                            .colorScheme
                                                            .onSurface,
                                                ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            if (note.checklist.length > 4)
                              Padding(
                                padding: const EdgeInsets.only(top: 2.0),
                                child: Text(
                                  '+ ${note.checklist.length - 4} more',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                              ),
                            if (hasContent) const SizedBox(height: 8),
                          ],
                          if (hasContent)
                            Text.rich(
                              MarkdownFormatter.buildPreviewSpans(
                                note.content,
                                theme,
                                theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  height: SensusMetrics.previewLineHeight,
                                ),
                              ),
                              maxLines: 10,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (note.drawings.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            DrawingPreviewWidget(
                              drawing: note.drawings.first,
                              maxHeight: SensusLayout.drawingPreviewHeight,
                            ),
                          ],
                          if (note.tables.isNotEmpty ||
                              note.attachments.any(
                                (a) =>
                                    a.isAudio ||
                                    (!a.isImage &&
                                        a.type != AttachmentType.drawing),
                              )) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                if (note.tables.isNotEmpty)
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: const Icon(
                                      Icons.table_chart_outlined,
                                      size: SensusIconSizes.inline,
                                    ),
                                    label: Text(
                                      note.tables.length == 1
                                          ? 'Table'
                                          : '${note.tables.length} tables',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    padding: EdgeInsets.zero,
                                    labelPadding: const EdgeInsets.only(
                                      right: 6,
                                    ),
                                  ),
                                ...note.attachments
                                    .where(
                                      (a) =>
                                          a.isAudio ||
                                          (!a.isImage &&
                                              a.type !=
                                                  AttachmentType.drawing),
                                    )
                                    .map(
                                      (a) => Chip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: Icon(
                                          a.isAudio
                                              ? Icons.graphic_eq_rounded
                                              : Icons.attach_file_rounded,
                                          size: SensusIconSizes.inline,
                                        ),
                                        label: Text(
                                          a.name.isNotEmpty
                                              ? a.name
                                              : (a.isAudio
                                                    ? 'Audio'
                                                    : 'File'),
                                          style: theme.textTheme.labelSmall,
                                        ),
                                        padding: EdgeInsets.zero,
                                        labelPadding: const EdgeInsets.only(
                                          right: 6,
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ],
                          if (!hasTitle &&
                              !hasContent &&
                              !hasImage &&
                              note.checklist.isEmpty &&
                              note.tables.isEmpty &&
                              note.attachments.isEmpty &&
                              note.drawings.isEmpty)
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
              if (hasLabels || isSelectionMode)
                Positioned(
                  top: 8,
                  right: 8,
                  left: 8,
                  child: Row(
                    children: [
                      if (isSelectionMode)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ExcludeSemantics(
                            child: IgnorePointer(
                              child: Checkbox(
                                value: isSelected,
                                onChanged: (_) {},
                              ),
                            ),
                          ),
                        ),
                      if (hasLabels)
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: SensusLayout.bannerMaxWidth,
                              ),
                              child: Badge(
                                backgroundColor:
                                    theme.colorScheme.secondaryContainer,
                                textColor:
                                    theme.colorScheme.onSecondaryContainer,
                                label: Text(
                                  note.labels.join(', '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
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
