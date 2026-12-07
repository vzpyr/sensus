import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../utils/rich_markdown_codec.dart';
import 'note_attachment.dart';
import 'note_block.dart';
import 'note_checklist_item.dart';
import 'note_code_block.dart';
import 'note_drawing.dart';
import 'note_table.dart';

enum NoteFolder {
  notes(label: 'Notes', icon: Icons.notes_rounded),
  archive(label: 'Archive', icon: Icons.archive_outlined),
  trash(label: 'Trash', icon: Icons.delete_outline_rounded);

  final String label;
  final IconData icon;

  const NoteFolder({required this.label, required this.icon});
}

class Note {
  final String id;
  final String title;
  final List<NoteBlock> blocks;
  final DateTime createdAt;
  final DateTime updatedAt;
  final NoteFolder folder;
  final bool isPinned;
  final List<String> labels;
  final int? colorValue;
  final String? imageBlobId;
  final DateTime? trashedAt;

  Note._({
    required this.id,
    required this.title,
    required this.blocks,
    required this.createdAt,
    required this.updatedAt,
    required this.folder,
    required this.isPinned,
    required this.labels,
    this.colorValue,
    this.imageBlobId,
    this.trashedAt,
  });

  factory Note({
    required String id,
    required String title,
    List<NoteBlock>? blocks,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    NoteFolder folder = NoteFolder.notes,
    bool isPinned = false,
    List<String> labels = const [],
    int? colorValue,
    String? imageBlobId,
    DateTime? trashedAt,
    List<NoteChecklistItem>? checklist,
    List<NoteTable>? tables,
    List<NoteAttachment>? attachments,
    List<NoteDrawing>? drawings,
  }) {
    List<NoteBlock> effectiveBlocks;
    if (blocks != null) {
      effectiveBlocks = blocks;
    } else {
      effectiveBlocks = [];
      if (attachments != null) {
        for (final a in attachments) {
          effectiveBlocks.add(
            NoteBlock(id: a.id, type: NoteBlockType.attachment, attachment: a),
          );
        }
      }
      if (tables != null) {
        for (final t in tables) {
          effectiveBlocks.add(
            NoteBlock(id: t.id, type: NoteBlockType.table, table: t),
          );
        }
      }
      if (drawings != null) {
        for (final d in drawings) {
          effectiveBlocks.add(
            NoteBlock(id: d.id, type: NoteBlockType.drawing, drawing: d),
          );
        }
      }
      if (checklist != null && checklist.isNotEmpty) {
        effectiveBlocks.add(
          NoteBlock(
            id: 'checklist_$id',
            type: NoteBlockType.checklist,
            checklist: checklist,
          ),
        );
      }
      if (content != null && content.isNotEmpty) {
        effectiveBlocks.add(
          NoteBlock(id: 'text_$id', type: NoteBlockType.text, text: content),
        );
      }
    }
    final now = DateTime.now().toUtc();
    return Note._(
      id: id,
      title: title,
      blocks: effectiveBlocks,
      createdAt: (createdAt ?? now).toUtc(),
      updatedAt: (updatedAt ?? now).toUtc(),
      folder: folder,
      isPinned: isPinned,
      labels: labels,
      colorValue: colorValue,
      imageBlobId: imageBlobId,
      trashedAt: trashedAt?.toUtc(),
    );
  }

  bool get pinned => isPinned;

  bool get hasBackgroundImage => imageBlobId != null && imageBlobId!.isNotEmpty;

  String get content => blocks
      .where((b) => b.type == NoteBlockType.text)
      .map((b) => b.text)
      .join('\n');

  late final String searchableText = _buildSearchableText();

  String _buildSearchableText() => [
    title,
    ...labels,
    for (final block in blocks) ...[
      RichMarkdownCodec.decode(block.text).cleanText,
      for (final item in block.checklist) item.text,
      for (final row in block.table?.rows ?? const <List<String>>[]) ...row,
      ...?block.table?.headers,
      block.attachment?.name ?? '',
      block.codeBlock?.code ?? '',
      for (final preview in block.linkPreviews) ...[
        if (!preview.isDismissed) ...[
          preview.title,
          preview.url,
          if (preview.description != null) preview.description!,
        ],
      ],
    ],
  ].where((part) => part.isNotEmpty).join('\n').toLowerCase();

  List<NoteChecklistItem> get checklist => blocks
      .where((b) => b.type == NoteBlockType.checklist)
      .expand((b) => b.checklist)
      .toList();

  List<NoteTable> get tables => blocks
      .where((b) => b.type == NoteBlockType.table && b.table != null)
      .map((b) => b.table!)
      .toList();

  List<NoteDrawing> get drawings => blocks
      .where((b) => b.type == NoteBlockType.drawing && b.drawing != null)
      .map((b) => b.drawing!)
      .toList();

  List<NoteAttachment> get attachments => blocks
      .where((b) => b.type == NoteBlockType.attachment && b.attachment != null)
      .map((b) => b.attachment!)
      .toList();

  List<NoteCodeBlock> get codeBlocks => blocks
      .where((b) => b.type == NoteBlockType.code && b.codeBlock != null)
      .map((b) => b.codeBlock!)
      .toList();

  Note copyWith({
    String? id,
    String? title,
    List<NoteBlock>? blocks,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    NoteFolder? folder,
    bool? isPinned,
    List<String>? labels,
    int? colorValue,
    String? imageBlobId,
    DateTime? trashedAt,
    List<NoteChecklistItem>? checklist,
    List<NoteTable>? tables,
    List<NoteAttachment>? attachments,
    List<NoteDrawing>? drawings,
    bool clearColor = false,
    bool clearImage = false,
    bool clearTrashedAt = false,
  }) {
    List<NoteBlock>? resolvedBlocks = blocks;
    if (resolvedBlocks == null &&
        (content != null ||
            checklist != null ||
            tables != null ||
            attachments != null ||
            drawings != null)) {
      resolvedBlocks = [];
      if (attachments != null) {
        for (final a in attachments) {
          resolvedBlocks.add(
            NoteBlock(id: a.id, type: NoteBlockType.attachment, attachment: a),
          );
        }
      } else {
        resolvedBlocks.addAll(
          this.blocks.where((b) => b.type == NoteBlockType.attachment),
        );
      }

      if (tables != null) {
        for (final t in tables) {
          resolvedBlocks.add(
            NoteBlock(id: t.id, type: NoteBlockType.table, table: t),
          );
        }
      } else {
        resolvedBlocks.addAll(
          this.blocks.where((b) => b.type == NoteBlockType.table),
        );
      }

      if (drawings != null) {
        for (final d in drawings) {
          resolvedBlocks.add(
            NoteBlock(id: d.id, type: NoteBlockType.drawing, drawing: d),
          );
        }
      } else {
        resolvedBlocks.addAll(
          this.blocks.where((b) => b.type == NoteBlockType.drawing),
        );
      }

      if (checklist != null) {
        if (checklist.isNotEmpty) {
          resolvedBlocks.add(
            NoteBlock(
              id: 'checklist_${id ?? this.id}',
              type: NoteBlockType.checklist,
              checklist: checklist,
            ),
          );
        }
      } else {
        resolvedBlocks.addAll(
          this.blocks.where((b) => b.type == NoteBlockType.checklist),
        );
      }

      if (content != null) {
        if (content.isNotEmpty) {
          resolvedBlocks.add(
            NoteBlock(
              id: 'text_${id ?? this.id}',
              type: NoteBlockType.text,
              text: content,
            ),
          );
        }
      } else {
        resolvedBlocks.addAll(
          this.blocks.where((b) => b.type == NoteBlockType.text),
        );
      }
    }

    return Note._(
      id: id ?? this.id,
      title: title ?? this.title,
      blocks: resolvedBlocks ?? this.blocks,
      createdAt: (createdAt ?? this.createdAt).toUtc(),
      updatedAt: (updatedAt ?? this.updatedAt).toUtc(),
      folder: folder ?? this.folder,
      isPinned: isPinned ?? this.isPinned,
      labels: labels ?? this.labels,
      colorValue: clearColor ? null : (colorValue ?? this.colorValue),
      imageBlobId: clearImage ? null : (imageBlobId ?? this.imageBlobId),
      trashedAt: clearTrashedAt ? null : (trashedAt ?? this.trashedAt),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Note &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          createdAt.isAtSameMomentAs(other.createdAt) &&
          updatedAt.isAtSameMomentAs(other.updatedAt) &&
          folder == other.folder &&
          isPinned == other.isPinned &&
          colorValue == other.colorValue &&
          imageBlobId == other.imageBlobId &&
          trashedAt == other.trashedAt &&
          listEquals(labels, other.labels) &&
          listEquals(blocks, other.blocks);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    createdAt.toUtc().microsecondsSinceEpoch,
    updatedAt.toUtc().microsecondsSinceEpoch,
    folder,
    isPinned,
    colorValue,
    imageBlobId,
    trashedAt,
    Object.hashAll(labels),
    Object.hashAll(blocks),
  );
}
