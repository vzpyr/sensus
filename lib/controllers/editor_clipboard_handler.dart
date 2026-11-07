import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/clipboard_paste_service.dart';
import '../utils/attachment_builder.dart';
import 'rich_markdown_editing_controller.dart';

class EditorClipboardHandler {
  final ClipboardPasteService clipboardPasteService;
  final Future<String> Function(
    Uint8List bytes, {
    String? mimeType,
    String? customBlobId,
  })
  storeBlob;
  final Future<void> Function(String blobId) deleteBlob;

  const EditorClipboardHandler({
    required this.clipboardPasteService,
    required this.storeBlob,
    required this.deleteBlob,
  });

  Future<ClipboardPasteResult> readClipboard() => clipboardPasteService.read();

  Future<List<NoteBlock>> processAttachments({
    required List<PastedAttachment> attachments,
    required bool Function() isCancelled,
  }) async {
    final blocks = <NoteBlock>[];
    for (final pasted in attachments) {
      if (isCancelled()) break;
      final block = await buildMediaBlock(
        name: pasted.name,
        bytes: pasted.bytes,
        mimeType: pasted.mimeType,
        storeBlob: storeBlob,
        isCancelled: isCancelled,
      );
      if (isCancelled()) {
        final blobId = block?.attachment?.blobId;
        if (blobId != null && blobId.isNotEmpty) {
          unawaited(deleteBlob(blobId));
        }
        break;
      }
      if (block != null) {
        blocks.add(block);
      }
    }
    return blocks;
  }

  Future<NoteBlock?> pickAndBuildMediaBlock({
    required bool Function() isCancelled,
  }) async {
    final file = await FilePicker.pickFile();
    if (file == null || isCancelled()) return null;
    final bytes = await file.readAsBytes();
    if (isCancelled()) return null;
    final block = await buildMediaBlock(
      name: file.name,
      bytes: bytes,
      storeBlob: storeBlob,
      isCancelled: isCancelled,
    );
    if (isCancelled()) {
      final blobId = block?.attachment?.blobId;
      if (blobId != null && blobId.isNotEmpty) {
        unawaited(deleteBlob(blobId));
      }
      return null;
    }
    return block;
  }

  void pasteTextIntoBlock({
    required NoteBlock block,
    required String text,
    required RichMarkdownEditingController controller,
    required void Function(String updatedText) onTextChanged,
  }) {
    final current = controller.text;
    final selection = controller.selection;
    final start = selection.isValid ? selection.start : current.length;
    final end = selection.isValid ? selection.end : current.length;
    final updated = current.replaceRange(start, end, text);
    controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + text.length),
    );
    onTextChanged(updated);
  }
}
