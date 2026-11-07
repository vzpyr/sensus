import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../controllers/note_search_controller.dart';

import '../../models/note_attachment.dart';
import '../../models/note_block.dart';
import '../../models/note_drawing.dart';
import '../../models/note_table.dart';
import '../../services/link_preview_service.dart';
import 'editor_content_width.dart';
import '../cards/link_preview_card.dart';
import '../cards/note_attachment_card.dart';
import '../cards/note_audio_card.dart';
import 'note_checklist_view.dart';
import '../editor/note_drawing_canvas.dart';
import 'note_table_view.dart';
import '../../theme/sensus_tokens.dart';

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
  final Color? backgroundColor;
  final Future<String> Function(Uint8List bytes, {String? mimeType})? storeBlob;
  final Future<Uint8List> Function(String blobId)? loadBlobBytes;
  final NoteSearchController? searchController;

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
    this.viewportHeight,
    this.textController,
    this.textFocusNode,
    this.contentInsertionConfiguration,
    this.backgroundColor,
    this.storeBlob,
    this.loadBlobBytes,
    this.searchController,
  });

  Widget _buildContent(BuildContext context) {
    switch (block.type) {
      case NoteBlockType.text:
        final hasActivePreview =
            LinkPreviewService.previewsEnabled.value &&
            block.linkPreview != null &&
            !block.linkPreview!.isDismissed;
        final isLastBlock = index == blockCount - 1;
        final minHeight =
            (isLastBlock && !hasActivePreview && viewportHeight != null)
            ? viewportHeight
            : null;

        Widget field = TextField(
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
        );

        if (minHeight != null) {
          field = ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: field,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            field,
            if (hasActivePreview) ...[
              const SizedBox(height: SensusSpacing.sm),
              LinkPreviewCard(
                preview: block.linkPreview!,
                searchQuery: searchController?.searchQuery,
                activeTitleMatch: searchController?.activeMatchFor(
                  block.id,
                  'preview_title',
                ),
                activeUrlMatch: searchController?.activeMatchFor(
                  block.id,
                  'preview_url',
                ),
                activeDescMatch: searchController?.activeMatchFor(
                  block.id,
                  'preview_desc',
                ),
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
            ],
          ],
        );

      case NoteBlockType.checklist:
        return NoteChecklistView(
          items: block.checklist,
          searchController: searchController,
          blockId: block.id,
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
          searchController: searchController,
          blockId: block.id,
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
        final isTargetActive =
            searchController?.isTargetActive(block.id, attachment.id) ?? false;
        final activeRange = searchController?.activeMatchFor(
          block.id,
          attachment.id,
        );
        if (attachment.type == AttachmentType.audio || attachment.isAudio) {
          return NoteAudioCard(
            attachment: attachment,
            onUpdated: (updated) =>
                onBlockChanged(block.copyWith(attachment: updated)),
            onDeleted: () => onBlockDeleted(index),
            showDeleteAction: false,
            storeBlob: storeBlob,
            loadBlobBytes: loadBlobBytes,
            searchQuery: searchController?.searchQuery,
            activeMatchRange: activeRange,
            isTargetActive: isTargetActive,
          );
        }
        return NoteAttachmentCard(
          attachment: attachment,
          onUpdated: (updated) =>
              onBlockChanged(block.copyWith(attachment: updated)),
          onDeleted: () => onBlockDeleted(index),
          showDeleteAction: false,
          backgroundColor: backgroundColor,
          storeBlob: storeBlob,
          loadBlobBytes: loadBlobBytes,
          searchQuery: searchController?.searchQuery,
          activeMatchRange: activeRange,
          isTargetActive: isTargetActive,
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
      return Container(
        key: tileKey,
        padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
        child: content,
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
