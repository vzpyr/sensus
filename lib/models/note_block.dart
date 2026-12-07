import 'package:flutter/foundation.dart';

import 'link_preview.dart';
import 'note_attachment.dart';
import 'note_checklist_item.dart';
import 'note_code_block.dart';
import 'note_drawing.dart';
import 'note_table.dart';

enum NoteBlockType { text, checklist, table, drawing, attachment, code }

sealed class NoteBlockContent {
  const NoteBlockContent();

  NoteBlockType get type;

  Map<String, dynamic> toJson();
}

class TextBlockContent extends NoteBlockContent {
  final String text;
  final List<LinkPreview> linkPreviews;

  const TextBlockContent({this.text = '', this.linkPreviews = const []});

  @override
  NoteBlockType get type => NoteBlockType.text;

  TextBlockContent copyWith({String? text, List<LinkPreview>? linkPreviews}) {
    return TextBlockContent(
      text: text ?? this.text,
      linkPreviews: linkPreviews ?? this.linkPreviews,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type.name,
    'text': text,
    if (linkPreviews.isNotEmpty)
      'linkPreviews': linkPreviews.map((preview) => preview.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TextBlockContent &&
          text == other.text &&
          listEquals(linkPreviews, other.linkPreviews);

  @override
  int get hashCode => Object.hash(text, Object.hashAll(linkPreviews));
}

class ChecklistBlockContent extends NoteBlockContent {
  final List<NoteChecklistItem> items;

  const ChecklistBlockContent({this.items = const []});

  @override
  NoteBlockType get type => NoteBlockType.checklist;

  ChecklistBlockContent copyWith({List<NoteChecklistItem>? items}) {
    return ChecklistBlockContent(items: items ?? this.items);
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type.name,
    'checklist': items.map((c) => c.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChecklistBlockContent && listEquals(items, other.items);

  @override
  int get hashCode => Object.hashAll(items);
}

class TableBlockContent extends NoteBlockContent {
  final NoteTable table;

  const TableBlockContent({required this.table});

  @override
  NoteBlockType get type => NoteBlockType.table;

  TableBlockContent copyWith({NoteTable? table}) {
    return TableBlockContent(table: table ?? this.table);
  }

  @override
  Map<String, dynamic> toJson() => {'type': type.name, 'table': table.toJson()};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TableBlockContent && table == other.table;

  @override
  int get hashCode => table.hashCode;
}

class DrawingBlockContent extends NoteBlockContent {
  final NoteDrawing drawing;

  const DrawingBlockContent({required this.drawing});

  @override
  NoteBlockType get type => NoteBlockType.drawing;

  DrawingBlockContent copyWith({NoteDrawing? drawing}) {
    return DrawingBlockContent(drawing: drawing ?? this.drawing);
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type.name,
    'drawing': drawing.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DrawingBlockContent && drawing == other.drawing;

  @override
  int get hashCode => drawing.hashCode;
}

class AttachmentBlockContent extends NoteBlockContent {
  final NoteAttachment attachment;

  const AttachmentBlockContent({required this.attachment});

  @override
  NoteBlockType get type => NoteBlockType.attachment;

  AttachmentBlockContent copyWith({NoteAttachment? attachment}) {
    return AttachmentBlockContent(attachment: attachment ?? this.attachment);
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type.name,
    'attachment': attachment.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttachmentBlockContent && attachment == other.attachment;

  @override
  int get hashCode => attachment.hashCode;
}

class CodeBlockContent extends NoteBlockContent {
  final NoteCodeBlock codeBlock;

  const CodeBlockContent({required this.codeBlock});

  @override
  NoteBlockType get type => NoteBlockType.code;

  CodeBlockContent copyWith({NoteCodeBlock? codeBlock}) {
    return CodeBlockContent(codeBlock: codeBlock ?? this.codeBlock);
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type.name,
    'codeBlock': codeBlock.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CodeBlockContent && codeBlock == other.codeBlock;

  @override
  int get hashCode => codeBlock.hashCode;
}

class NoteBlock {
  final String id;
  final NoteBlockContent content;

  const NoteBlock._({required this.id, required this.content});

  factory NoteBlock({
    required String id,
    NoteBlockContent? content,
    NoteBlockType? type,
    String text = '',
    List<NoteChecklistItem> checklist = const [],
    NoteTable? table,
    NoteDrawing? drawing,
    NoteAttachment? attachment,
    NoteCodeBlock? codeBlock,
    List<LinkPreview> linkPreviews = const [],
  }) {
    if (content != null) {
      return NoteBlock._(id: id, content: content);
    }
    final effectiveType =
        type ??
        (codeBlock != null
            ? NoteBlockType.code
            : (table != null
                  ? NoteBlockType.table
                  : (drawing != null
                        ? NoteBlockType.drawing
                        : (attachment != null
                              ? NoteBlockType.attachment
                              : (checklist.isNotEmpty
                                    ? NoteBlockType.checklist
                                    : NoteBlockType.text)))));

    return switch (effectiveType) {
      NoteBlockType.text => NoteBlock.text(
        id: id,
        text: text,
        linkPreviews: linkPreviews,
      ),
      NoteBlockType.checklist => NoteBlock.checklist(id: id, items: checklist),
      NoteBlockType.table => NoteBlock.table(
        id: id,
        table: table ?? const NoteTable(id: '', headers: [], rows: []),
      ),
      NoteBlockType.drawing => NoteBlock.drawing(
        id: id,
        drawing: drawing ?? const NoteDrawing(id: '', strokes: []),
      ),
      NoteBlockType.attachment => NoteBlock.attachment(
        id: id,
        attachment:
            attachment ??
            const NoteAttachment(
              id: '',
              name: '',
              blobId: '',
              type: AttachmentType.file,
              mimeType: '',
            ),
      ),
      NoteBlockType.code => NoteBlock.code(
        id: id,
        codeBlock: codeBlock ?? const NoteCodeBlock(id: ''),
      ),
    };
  }

  factory NoteBlock.text({
    required String id,
    String text = '',
    List<LinkPreview> linkPreviews = const [],
  }) => NoteBlock._(
    id: id,
    content: TextBlockContent(text: text, linkPreviews: linkPreviews),
  );

  factory NoteBlock.checklist({
    required String id,
    List<NoteChecklistItem> items = const [],
  }) => NoteBlock._(
    id: id,
    content: ChecklistBlockContent(items: items),
  );

  factory NoteBlock.table({required String id, required NoteTable table}) =>
      NoteBlock._(
        id: id,
        content: TableBlockContent(table: table),
      );

  factory NoteBlock.drawing({
    required String id,
    required NoteDrawing drawing,
  }) => NoteBlock._(
    id: id,
    content: DrawingBlockContent(drawing: drawing),
  );

  factory NoteBlock.attachment({
    required String id,
    required NoteAttachment attachment,
  }) => NoteBlock._(
    id: id,
    content: AttachmentBlockContent(attachment: attachment),
  );

  factory NoteBlock.code({
    required String id,
    required NoteCodeBlock codeBlock,
  }) => NoteBlock._(
    id: id,
    content: CodeBlockContent(codeBlock: codeBlock),
  );

  NoteBlockType get type => content.type;

  String get text =>
      content is TextBlockContent ? (content as TextBlockContent).text : '';

  List<NoteChecklistItem> get checklist => content is ChecklistBlockContent
      ? (content as ChecklistBlockContent).items
      : const [];

  NoteTable? get table => content is TableBlockContent
      ? (content as TableBlockContent).table
      : null;

  NoteDrawing? get drawing => content is DrawingBlockContent
      ? (content as DrawingBlockContent).drawing
      : null;

  NoteAttachment? get attachment => content is AttachmentBlockContent
      ? (content as AttachmentBlockContent).attachment
      : null;

  NoteCodeBlock? get codeBlock => content is CodeBlockContent
      ? (content as CodeBlockContent).codeBlock
      : null;

  List<LinkPreview> get linkPreviews => content is TextBlockContent
      ? (content as TextBlockContent).linkPreviews
      : const [];

  bool get hasActiveLinkPreviews =>
      linkPreviews.any((preview) => !preview.isDismissed);

  NoteBlock copyWith({
    String? id,
    NoteBlockContent? content,
    NoteBlockType? type,
    String? text,
    List<NoteChecklistItem>? checklist,
    NoteTable? table,
    NoteDrawing? drawing,
    NoteAttachment? attachment,
    NoteCodeBlock? codeBlock,
    List<LinkPreview>? linkPreviews,
  }) {
    final nextId = id ?? this.id;
    if (content != null) {
      return NoteBlock._(id: nextId, content: content);
    }

    final targetType = type ?? this.type;
    return switch (targetType) {
      NoteBlockType.text => NoteBlock.text(
        id: nextId,
        text: text ?? this.text,
        linkPreviews: linkPreviews ?? this.linkPreviews,
      ),
      NoteBlockType.checklist => NoteBlock.checklist(
        id: nextId,
        items: checklist ?? this.checklist,
      ),
      NoteBlockType.table => NoteBlock.table(
        id: nextId,
        table: table ?? this.table!,
      ),
      NoteBlockType.drawing => NoteBlock.drawing(
        id: nextId,
        drawing: drawing ?? this.drawing!,
      ),
      NoteBlockType.attachment => NoteBlock.attachment(
        id: nextId,
        attachment: attachment ?? this.attachment!,
      ),
      NoteBlockType.code => NoteBlock.code(
        id: nextId,
        codeBlock: codeBlock ?? this.codeBlock!,
      ),
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'text': text,
    'checklist': checklist.map((c) => c.toJson()).toList(),
    'table': table?.toJson(),
    'drawing': drawing?.toJson(),
    'attachment': attachment?.toJson(),
    if (codeBlock != null) 'codeBlock': codeBlock!.toJson(),
    if (linkPreviews.isNotEmpty)
      'linkPreviews': linkPreviews.map((preview) => preview.toJson()).toList(),
  };

  factory NoteBlock.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String? ?? 'text';
    final type = NoteBlockType.values.firstWhere(
      (e) => e.name == typeStr,
      orElse: () => NoteBlockType.text,
    );
    final id = json['id'] as String? ?? '';
    final rawChecklist = json['checklist'] as List<dynamic>? ?? [];

    return switch (type) {
      NoteBlockType.text => NoteBlock.text(
        id: id,
        text: json['text'] as String? ?? '',
        linkPreviews: (json['linkPreviews'] as List<dynamic>? ?? const [])
            .map(
              (preview) =>
                  LinkPreview.fromJson(preview as Map<String, dynamic>),
            )
            .toList(),
      ),
      NoteBlockType.checklist => NoteBlock.checklist(
        id: id,
        items: rawChecklist
            .map((c) => NoteChecklistItem.fromJson(c as Map<String, dynamic>))
            .toList(),
      ),
      NoteBlockType.table => NoteBlock.table(
        id: id,
        table: json['table'] != null
            ? NoteTable.fromJson(json['table'] as Map<String, dynamic>)
            : const NoteTable(id: '', headers: [], rows: []),
      ),
      NoteBlockType.drawing => NoteBlock.drawing(
        id: id,
        drawing: json['drawing'] != null
            ? NoteDrawing.fromJson(json['drawing'] as Map<String, dynamic>)
            : const NoteDrawing(id: '', strokes: []),
      ),
      NoteBlockType.attachment => NoteBlock.attachment(
        id: id,
        attachment: json['attachment'] != null
            ? NoteAttachment.fromJson(
                json['attachment'] as Map<String, dynamic>,
              )
            : const NoteAttachment(
                id: '',
                name: '',
                blobId: '',
                type: AttachmentType.file,
                mimeType: '',
              ),
      ),
      NoteBlockType.code => NoteBlock.code(
        id: id,
        codeBlock: json['codeBlock'] != null
            ? NoteCodeBlock.fromJson(json['codeBlock'] as Map<String, dynamic>)
            : NoteCodeBlock(id: id),
      ),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteBlock && id == other.id && content == other.content;

  @override
  int get hashCode => Object.hash(id, content);
}
