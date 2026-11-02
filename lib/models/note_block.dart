import 'package:flutter/foundation.dart';

import 'note_attachment.dart';
import 'note_checklist_item.dart';
import 'note_drawing.dart';
import 'link_preview.dart';
import 'note_table.dart';

enum NoteBlockType { text, checklist, table, drawing, attachment }

class NoteBlock {
  final String id;
  final NoteBlockType type;
  final String text;
  final List<NoteChecklistItem> checklist;
  final NoteTable? table;
  final NoteDrawing? drawing;
  final NoteAttachment? attachment;
  final LinkPreview? linkPreview;

  const NoteBlock({
    required this.id,
    required this.type,
    this.text = '',
    this.checklist = const [],
    this.table,
    this.drawing,
    this.attachment,
    this.linkPreview,
  });

  NoteBlock copyWith({
    String? id,
    NoteBlockType? type,
    String? text,
    List<NoteChecklistItem>? checklist,
    NoteTable? table,
    NoteDrawing? drawing,
    NoteAttachment? attachment,
    LinkPreview? linkPreview,
    bool clearLinkPreview = false,
  }) {
    return NoteBlock(
      id: id ?? this.id,
      type: type ?? this.type,
      text: text ?? this.text,
      checklist: checklist ?? this.checklist,
      table: table ?? this.table,
      drawing: drawing ?? this.drawing,
      attachment: attachment ?? this.attachment,
      linkPreview: clearLinkPreview ? null : (linkPreview ?? this.linkPreview),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'text': text,
    'checklist': checklist.map((c) => c.toJson()).toList(),
    'table': table?.toJson(),
    'drawing': drawing?.toJson(),
    'attachment': attachment?.toJson(),
    'linkPreview': linkPreview?.toJson(),
  };

  factory NoteBlock.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String? ?? 'text';
    final type = NoteBlockType.values.firstWhere(
      (e) => e.name == typeStr,
      orElse: () => NoteBlockType.text,
    );
    final rawChecklist = json['checklist'] as List<dynamic>? ?? [];
    return NoteBlock(
      id: json['id'] as String? ?? '',
      type: type,
      text: json['text'] as String? ?? '',
      checklist: rawChecklist
          .map((c) => NoteChecklistItem.fromJson(c as Map<String, dynamic>))
          .toList(),
      table: json['table'] != null
          ? NoteTable.fromJson(json['table'] as Map<String, dynamic>)
          : null,
      drawing: json['drawing'] != null
          ? NoteDrawing.fromJson(json['drawing'] as Map<String, dynamic>)
          : null,
      attachment: json['attachment'] != null
          ? NoteAttachment.fromJson(json['attachment'] as Map<String, dynamic>)
          : null,
      linkPreview: json['linkPreview'] != null
          ? LinkPreview.fromJson(json['linkPreview'] as Map<String, dynamic>)
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteBlock &&
          id == other.id &&
          type == other.type &&
          text == other.text &&
          listEquals(checklist, other.checklist) &&
          table == other.table &&
          drawing == other.drawing &&
          attachment == other.attachment &&
          linkPreview == other.linkPreview;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    text,
    Object.hashAll(checklist),
    table,
    drawing,
    attachment,
    linkPreview,
  );
}
