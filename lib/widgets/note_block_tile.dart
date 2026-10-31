import 'dart:math' as math;

import 'package:flutter/material.dart';


import '../models/note_attachment.dart';
import '../models/note_block.dart';
import '../models/note_drawing.dart';
import '../models/note_table.dart';
import 'editor_content_width.dart';
import 'note_attachment_card.dart';
import 'note_audio_card.dart';
import 'note_checklist_view.dart';
import 'note_drawing_canvas.dart';
import 'note_table_view.dart';
import '../theme/sensus_tokens.dart';

class NoteBlockTile extends StatelessWidget {
  final NoteBlock block;
  final Key tileKey;
  final int index;
  final int blockCount;
  final double? viewportHeight;
  final bool isOnlyBlock;
  final bool hasBackgroundImage;
  final TextEditingController? textController;
  final FocusNode? textFocusNode;
  final ContentInsertionConfiguration? contentInsertionConfiguration;
  final bool showAddAbove;
  final ValueChanged<NoteBlock> onBlockChanged;
  final ValueChanged<int> onBlockDeleted;
  final VoidCallback onLineAbove;
  final VoidCallback onLineBelow;

  const NoteBlockTile({
    super.key,
    required this.block,
    required this.tileKey,
    required this.index,
    required this.blockCount,
    required this.isOnlyBlock,
    required this.hasBackgroundImage,
    required this.onBlockChanged,
    required this.onBlockDeleted,
    required this.onLineAbove,
    required this.onLineBelow,
    this.viewportHeight,
    this.textController,
    this.textFocusNode,
    this.contentInsertionConfiguration,
    this.showAddAbove = false,
  });

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);

    switch (block.type) {
      case NoteBlockType.text:
        return TextField(
          controller: textController,
          focusNode: textFocusNode,
          maxLines: null,
          textAlignVertical: TextAlignVertical.top,
          keyboardType: TextInputType.multiline,
          style: theme.textTheme.bodyLarge?.copyWith(
            height: SensusMetrics.noteLineHeight,
          ),
          decoration: InputDecoration(
            hintText: isOnlyBlock && !hasBackgroundImage ? 'Note' : null,
            hintStyle: theme.textTheme.bodyLarge?.copyWith(
              height: SensusMetrics.noteLineHeight,
              color: theme.colorScheme.outline.withValues(alpha: SensusOpacity.high),
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            isDense: true,
          ),
          onChanged: (value) => onBlockChanged(block.copyWith(text: value)),
          contentInsertionConfiguration: contentInsertionConfiguration,
        );

      case NoteBlockType.checklist:
        return NoteChecklistView(
          items: block.checklist,
          onChanged: (updated) {
            if (updated.isEmpty) {
              onBlockDeleted(index);
            } else {
              onBlockChanged(block.copyWith(checklist: updated));
            }
          },
          onDeleted: () => onBlockDeleted(index),
        );

      case NoteBlockType.table:
        return NoteTableView(
          table:
              block.table ??
              const NoteTable(
                id: '',
                headers: ['', ''],
                rows: [
                  ['', ''],
                  ['', ''],
                ],
              ),
          onChanged: (updated) =>
              onBlockChanged(block.copyWith(table: updated)),
          onDeleted: () => onBlockDeleted(index),
          showDeleteAction: false,
        );

      case NoteBlockType.drawing:
        return NoteDrawingCanvas(
          drawing: block.drawing ?? const NoteDrawing(id: '', strokes: []),
          onChanged: (updated) =>
              onBlockChanged(block.copyWith(drawing: updated)),
          onDeleted: () => onBlockDeleted(index),
          showDeleteAction: false,
        );

      case NoteBlockType.attachment:
        final attachment = block.attachment;
        if (attachment == null) return const SizedBox.shrink();
        if (attachment.type == AttachmentType.audio || attachment.isAudio) {
          return NoteAudioCard(
            attachment: attachment,
            onUpdated: (updated) =>
                onBlockChanged(block.copyWith(attachment: updated)),
            onDeleted: () => onBlockDeleted(index),
            showDeleteAction: false,
          );
        }
        return NoteAttachmentCard(
          attachment: attachment,
          onDeleted: () => onBlockDeleted(index),
          showDeleteAction: false,
        );
    }
  }

  Widget _buildTrailingControls(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: SensusSpacing.xs, left: SensusSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReorderableDragStartListener(
            index: index,
            child: IconButton(
              icon: const Icon(
                Icons.drag_indicator_rounded,
                size: SensusIconSizes.standard,
              ),
              tooltip: 'Drag to reorder',
              visualDensity: VisualDensity.compact,
              onPressed: () {},
            ),
          ),
          if (showAddAbove)
            IconButton(
              icon: const Icon(
                Icons.add_rounded,
                size: SensusIconSizes.standard,
              ),
              tooltip: 'Add line above',
              visualDensity: VisualDensity.compact,
              onPressed: onLineAbove,
            ),
          IconButton(
            icon: const Icon(Icons.add_rounded, size: SensusIconSizes.standard),
            tooltip: 'Add line below',
            visualDensity: VisualDensity.compact,
            onPressed: onLineBelow,
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: SensusIconSizes.standard,
            ),
            tooltip: 'Delete block',
            visualDensity: VisualDensity.compact,
            onPressed: () => onBlockDeleted(index),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildContent(context);

    if (block.type == NoteBlockType.text) {
      final effectiveViewportHeight =
          viewportHeight ?? MediaQuery.sizeOf(context).height * SensusLayout.viewportHeightFactor;
      final minHeight = index == blockCount - 1
          ? math.max(effectiveViewportHeight - SensusMetrics.imagePreviewHeight, SensusLayout.minTextBlockHeight)
          : SensusSpacing.none;
      return Container(
        key: tileKey,
        constraints: BoxConstraints(minHeight: minHeight),
        padding: const EdgeInsets.symmetric(horizontal: SensusSpacing.xxs),
        child: content,
      );
    }

    return Container(
      key: tileKey,
      margin: const EdgeInsets.symmetric(vertical: SensusSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (block.type == NoteBlockType.table)
            Flexible(child: IntrinsicWidth(child: content))
          else
            Expanded(child: EditorContentWidth(child: content)),
          _buildTrailingControls(context),
        ],
      ),
    );
  }
}
