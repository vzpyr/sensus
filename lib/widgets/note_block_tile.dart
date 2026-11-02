import 'package:flutter/material.dart';

import '../models/note_attachment.dart';
import '../models/note_block.dart';
import '../models/note_drawing.dart';
import '../models/note_table.dart';
import 'editor_content_width.dart';
import 'link_preview_card.dart';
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
  final ValueChanged<NoteBlock> onBlockChanged;
  final ValueChanged<int> onBlockDeleted;
  final VoidCallback? onAddTextBlockBelow;
  final Color? backgroundColor;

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
    this.onAddTextBlockBelow,
    this.viewportHeight,
    this.textController,
    this.textFocusNode,
    this.contentInsertionConfiguration,
    this.backgroundColor,
  });

  Widget _buildContent(BuildContext context) {
    switch (block.type) {
      case NoteBlockType.text:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textController,
              focusNode: textFocusNode,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration.collapsed(
                hintText: isOnlyBlock && !hasBackgroundImage ? 'Note' : null,
              ),
              onChanged: (value) => onBlockChanged(block.copyWith(text: value)),
              contentInsertionConfiguration: contentInsertionConfiguration,
            ),
            if (block.linkPreview != null &&
                !block.linkPreview!.isDismissed) ...[
              const SizedBox(height: SensusSpacing.sm),
              LinkPreviewCard(
                preview: block.linkPreview!,
                onDismiss: () {
                  onBlockChanged(
                    block.copyWith(
                      linkPreview: block.linkPreview!.copyWith(
                        isDismissed: true,
                      ),
                    ),
                  );
                },
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAddTextBlockBelow,
                child: const SizedBox(height: SensusSpacing.md),
              ),
            ],
          ],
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
          onUpdated: (updated) =>
              onBlockChanged(block.copyWith(attachment: updated)),
          onDeleted: () => onBlockDeleted(index),
          showDeleteAction: false,
          backgroundColor: backgroundColor,
        );
    }
  }

  Widget _buildTrailingControls(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: SensusSpacing.xs,
        left: SensusSpacing.xs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReorderableDragStartListener(
            index: index,
            child: IconButton(
              icon: const Icon(Icons.drag_indicator_rounded),
              tooltip: 'Drag to reorder',
              onPressed: () {},
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Delete block',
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
      final isLastBlock = index == blockCount - 1;
      final minHeight = (isLastBlock && viewportHeight != null)
          ? (viewportHeight! * 0.6)
          : null;

      Widget textWidget = content;
      if (minHeight != null) {
        textWidget = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (block.linkPreview != null && !block.linkPreview!.isDismissed) {
              onAddTextBlockBelow?.call();
            } else {
              textFocusNode?.requestFocus();
            }
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: content,
          ),
        );
      }

      return Container(
        key: tileKey,
        padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
        child: textWidget,
      );
    }

    return Container(
      key: tileKey,
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: EditorContentWidth(child: content)),
          _buildTrailingControls(context),
        ],
      ),
    );
  }
}
