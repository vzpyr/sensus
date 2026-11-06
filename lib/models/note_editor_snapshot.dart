import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'note.dart';
import 'note_block.dart';
import 'format_state.dart';

class NoteEditorSnapshot {
  final String id;
  final String title;
  final List<NoteBlock> blocks;
  final String? activeBlockId;
  final NoteFolder folder;
  final bool isPinned;
  final List<String> labels;
  final int? colorValue;
  final String? imageBlobId;
  final DateTime? trashedAt;
  final Map<String, TextEditingValue> textSelections;
  final DateTime timestamp;

  NoteEditorSnapshot({
    required this.id,
    required this.title,
    required this.blocks,
    this.activeBlockId,
    required this.folder,
    required this.isPinned,
    required this.labels,
    this.colorValue,
    this.imageBlobId,
    this.trashedAt,
    required this.textSelections,
    required this.timestamp,
  });

  Set<String> get referencedBlobIds {
    final ids = <String>{};
    if (imageBlobId != null && imageBlobId!.isNotEmpty) {
      ids.add(imageBlobId!);
    }
    for (final block in blocks) {
      if (block.type == NoteBlockType.attachment && block.attachment != null) {
        if (block.attachment!.blobId.isNotEmpty) {
          ids.add(block.attachment!.blobId);
        }
      }
      if (block.type == NoteBlockType.drawing && block.drawing != null) {
        // NoteDrawing doesn't have backgroundBlobId in current model
      }
    }
    return ids;
  }

  NoteEditorSnapshot copyWith({
    String? id,
    String? title,
    List<NoteBlock>? blocks,
    String? activeBlockId,
    NoteFolder? folder,
    bool? isPinned,
    List<String>? labels,
    int? colorValue,
    String? imageBlobId,
    DateTime? trashedAt,
    Map<String, TextEditingValue>? textSelections,
    DateTime? timestamp,
  }) {
    return NoteEditorSnapshot(
      id: id ?? this.id,
      title: title ?? this.title,
      blocks: blocks ?? this.blocks,
      activeBlockId: activeBlockId ?? this.activeBlockId,
      folder: folder ?? this.folder,
      isPinned: isPinned ?? this.isPinned,
      labels: labels ?? this.labels,
      colorValue: colorValue ?? this.colorValue,
      imageBlobId: imageBlobId ?? this.imageBlobId,
      trashedAt: trashedAt ?? this.trashedAt,
      textSelections: textSelections ?? this.textSelections,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  static NoteEditorSnapshot fromCurrentState({
    required String title,
    required List<NoteBlock> blocks,
    required String? activeBlockId,
    required NoteFolder folder,
    required bool isPinned,
    required List<String> labels,
    required int? colorValue,
    required String? imageBlobId,
    required DateTime? trashedAt,
    required Map<String, TextEditingValue> textSelections,
  }) {
    return NoteEditorSnapshot(
      id: const Uuid().v4(),
      title: title,
      blocks: List<NoteBlock>.from(blocks.map((b) => b.copyWith())),
      activeBlockId: activeBlockId,
      folder: folder,
      isPinned: isPinned,
      labels: List<String>.from(labels),
      colorValue: colorValue,
      imageBlobId: imageBlobId,
      trashedAt: trashedAt,
      textSelections: Map<String, TextEditingValue>.from(textSelections),
      timestamp: DateTime.now(),
    );
  }
}

class TextControllerSnapshot {
  final String blockId;
  final String text;
  final TextSelection selection;
  final List<Set<InlineFormat>> charFormats;
  final List<HeadingLevel> lineHeadings;
  final Set<InlineFormat> activeTypingFormats;
  final bool hasExplicitTypingFormat;
  final String searchQuery;
  final List<TextRange> searchMatches;
  final int currentMatchIndex;

  TextControllerSnapshot({
    required this.blockId,
    required this.text,
    required this.selection,
    required this.charFormats,
    required this.lineHeadings,
    required this.activeTypingFormats,
    required this.hasExplicitTypingFormat,
    required this.searchQuery,
    required this.searchMatches,
    required this.currentMatchIndex,
  });
}
