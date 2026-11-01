import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cross_file/cross_file.dart';

import '../models/note_attachment.dart';
import '../models/note_block.dart';
import 'export_filename_formatter.dart';
import 'media_utils.dart';

class ExportedNotePayload {
  final String fileName;
  final String mimeType;
  final Uint8List bytes;
  final bool isZip;
  final String markdown;

  const ExportedNotePayload({
    required this.fileName,
    required this.mimeType,
    required this.bytes,
    required this.isZip,
    required this.markdown,
  });

  XFile toXFile() {
    return XFile.fromData(bytes, mimeType: mimeType, name: fileName);
  }
}

class _AttachmentExportEntry {
  final NoteAttachment attachment;
  final Uint8List bytes;
  final String fileName;
  final String relativePath;

  const _AttachmentExportEntry({
    required this.attachment,
    required this.bytes,
    required this.fileName,
    required this.relativePath,
  });
}

class NoteExporter {
  static String _sanitizeFileName(String name) {
    var sanitized = name.replaceAll(RegExp(r'[/\\:*?"<>|]'), '_').trim();
    if (sanitized.isEmpty) return 'attachment';
    return sanitized;
  }

  static String _extensionForMime(
    String mimeType, {
    required bool isAudio,
    required bool isImage,
  }) {
    if (isAudio) {
      if (mimeType.contains('aac')) return 'm4a';
      if (mimeType.contains('mp3') || mimeType.contains('mpeg')) return 'mp3';
      if (mimeType.contains('wav')) return 'wav';
      if (mimeType.contains('ogg')) return 'ogg';
      if (mimeType.contains('flac')) return 'flac';
      return 'm4a';
    }
    if (isImage) {
      if (mimeType.contains('png')) return 'png';
      if (mimeType.contains('jpeg') || mimeType.contains('jpg')) return 'jpg';
      if (mimeType.contains('gif')) return 'gif';
      if (mimeType.contains('webp')) return 'webp';
      if (mimeType.contains('bmp')) return 'bmp';
      if (mimeType.contains('svg')) return 'svg';
      return 'png';
    }
    if (mimeType.contains('pdf')) return 'pdf';
    if (mimeType.contains('zip')) return 'zip';
    if (mimeType.contains('json')) return 'json';
    if (mimeType.contains('text') || mimeType.contains('plain')) return 'txt';
    return 'bin';
  }

  static String _ensureFileNameWithExtension({
    required String rawName,
    required String mimeType,
    required bool isAudio,
    required bool isImage,
  }) {
    var sanitized = _sanitizeFileName(rawName);
    final dotIndex = sanitized.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < sanitized.length - 1) {
      return sanitized;
    }
    final ext = _extensionForMime(mimeType, isAudio: isAudio, isImage: isImage);
    return '$sanitized.$ext';
  }

  static Uint8List? _extractBytes(String data) {
    if (data.isEmpty) return null;
    try {
      final comma = data.indexOf(',');
      final b64 = comma != -1 ? data.substring(comma + 1) : data;
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  static String _buildMarkdownTable(
    List<String>? headers,
    List<List<String>>? rows,
  ) {
    final h = headers ?? const [];
    final r = rows ?? const [];
    if (h.isEmpty && r.isEmpty) return '';

    final colCount = math.max(
      h.length,
      r.isEmpty ? 0 : r.map((row) => row.length).fold(0, math.max),
    );
    if (colCount == 0) return '';

    final buffer = StringBuffer();
    final headerRow = List<String>.generate(
      colCount,
      (i) => i < h.length ? h[i].trim() : '',
    );
    buffer.writeln('| ${headerRow.join(' | ')} |');
    buffer.writeln('| ${List.filled(colCount, '---').join(' | ')} |');

    for (final row in r) {
      final rowCells = List<String>.generate(
        colCount,
        (i) => i < row.length ? row[i].trim() : '',
      );
      buffer.writeln('| ${rowCells.join(' | ')} |');
    }

    return buffer.toString().trimRight();
  }

  static ExportedNotePayload exportNote({
    required String title,
    required List<NoteBlock> blocks,
    List<String> labels = const [],
    DateTime? timestamp,
  }) {
    // 1. Process attachments
    final attachmentEntries = <String, _AttachmentExportEntry>{};
    final usedFileNames = <String>{};

    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (block.type != NoteBlockType.attachment || block.attachment == null) {
        continue;
      }
      final att = block.attachment!;
      final bytes = _extractBytes(att.data);
      if (bytes == null || bytes.isEmpty) continue;

      var fallbackName = att.name.trim();
      if (fallbackName.isEmpty) {
        if (att.isAudio) {
          fallbackName = 'recording_${i + 1}';
        } else if (att.isImage) {
          fallbackName = 'image_${i + 1}';
        } else {
          fallbackName = 'file_${i + 1}';
        }
      }

      var fileName = _ensureFileNameWithExtension(
        rawName: fallbackName,
        mimeType: att.mimeType,
        isAudio: att.isAudio,
        isImage: att.isImage,
      );

      if (usedFileNames.contains(fileName)) {
        final dot = fileName.lastIndexOf('.');
        final base = dot != -1 ? fileName.substring(0, dot) : fileName;
        final ext = dot != -1 ? fileName.substring(dot) : '';
        var counter = 1;
        while (usedFileNames.contains('${base}_$counter$ext')) {
          counter++;
        }
        fileName = '${base}_$counter$ext';
      }
      usedFileNames.add(fileName);

      attachmentEntries[att.id] = _AttachmentExportEntry(
        attachment: att,
        bytes: bytes,
        fileName: fileName,
        relativePath: 'attachments/$fileName',
      );
    }

    // 2. Compose Markdown
    final buffer = StringBuffer();
    final trimmedTitle = title.trim();
    if (trimmedTitle.isNotEmpty) {
      buffer.writeln('# $trimmedTitle\n');
    }

    for (final block in blocks) {
      switch (block.type) {
        case NoteBlockType.text:
          final text = block.text.trim();
          if (text.isNotEmpty) {
            buffer.writeln(text);
            buffer.writeln();
          }
          break;

        case NoteBlockType.checklist:
          if (block.checklist.isNotEmpty) {
            for (final item in block.checklist) {
              final check = item.isChecked ? '[x]' : '[ ]';
              buffer.writeln('- $check ${item.text.trim()}');
            }
            buffer.writeln();
          }
          break;

        case NoteBlockType.table:
          final tableMd = _buildMarkdownTable(
            block.table?.headers,
            block.table?.rows,
          );
          if (tableMd.isNotEmpty) {
            buffer.writeln(tableMd);
            buffer.writeln();
          }
          break;

        case NoteBlockType.drawing:
          final strokeCount = block.drawing?.strokes.length ?? 0;
          buffer.writeln('*[🎨 Drawing ($strokeCount strokes)]*');
          buffer.writeln();
          break;

        case NoteBlockType.attachment:
          final att = block.attachment;
          if (att == null) break;

          final entry = attachmentEntries[att.id];
          final linkPath = entry?.relativePath;

          if (linkPath != null) {
            final displayName = att.name.isNotEmpty
                ? att.name
                : entry!.fileName;
            if (att.isImage) {
              buffer.writeln('![$displayName]($linkPath)');
            } else if (att.isAudio) {
              buffer.writeln('<audio controls src="$linkPath"></audio>\n');
              buffer.writeln('[🎵 $displayName]($linkPath)');
            } else {
              final sizeText = att.sizeBytes != null
                  ? ' (${formatFileSize(att.sizeBytes!)})'
                  : '';
              buffer.writeln('[📎 $displayName$sizeText]($linkPath)');
            }
          } else {
            final fallback = att.name.isNotEmpty ? att.name : 'Attachment';
            buffer.writeln('*[📎 $fallback]*');
          }
          buffer.writeln();
          break;
      }
    }

    if (labels.isNotEmpty) {
      final tags = labels
          .where((l) => l.trim().isNotEmpty)
          .map((l) => '#${l.trim().replaceAll(' ', '_')}')
          .join(' ');
      if (tags.isNotEmpty) {
        buffer.writeln(tags);
        buffer.writeln();
      }
    }

    final markdown = buffer.toString().trimRight() + '\n';
    final baseSlug = ExportFilenameFormatter.formatNoteBaseName(
      title,
      timestamp,
    );

    // 3. Package output
    if (attachmentEntries.isEmpty) {
      final fileName = '$baseSlug.md';
      final mdBytes = Uint8List.fromList(utf8.encode(markdown));
      return ExportedNotePayload(
        fileName: fileName,
        mimeType: 'text/markdown',
        bytes: mdBytes,
        isZip: false,
        markdown: markdown,
      );
    } else {
      final archive = Archive();
      final mdBytes = Uint8List.fromList(utf8.encode(markdown));
      archive.addFile(ArchiveFile('$baseSlug.md', mdBytes.length, mdBytes));

      for (final entry in attachmentEntries.values) {
        archive.addFile(
          ArchiveFile(entry.relativePath, entry.bytes.length, entry.bytes),
        );
      }

      final zipData = ZipEncoder().encode(archive);
      final zipBytes = Uint8List.fromList(zipData);
      final fileName = '$baseSlug.zip';

      return ExportedNotePayload(
        fileName: fileName,
        mimeType: 'application/zip',
        bytes: zipBytes,
        isZip: true,
        markdown: markdown,
      );
    }
  }
}
