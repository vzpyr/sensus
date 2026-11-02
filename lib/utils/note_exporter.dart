import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';

import '../models/note_attachment.dart';
import '../models/note_block.dart';
import '../models/note_drawing.dart';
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

  static Future<Uint8List?> _renderDrawingToPng(NoteDrawing drawing) async {
    if (drawing.strokes.isEmpty) return null;

    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;

    for (final stroke in drawing.strokes) {
      for (int i = 0; i < stroke.points.length; i += 2) {
        final x = stroke.points[i];
        final y = stroke.points[i + 1];
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }

    if (!minX.isFinite || !minY.isFinite) return null;

    final contentW = (maxX - minX).clamp(1.0, 10000.0);
    final contentH = (maxY - minY).clamp(1.0, 10000.0);
    final width = (contentW + 48.0).ceilToDouble();
    final height = (contentH + 48.0).ceilToDouble();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width, height));

    final bgPaint = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), bgPaint);

    canvas.translate(24.0 - minX, 24.0 - minY);

    for (final stroke in drawing.strokes) {
      if (stroke.points.length < 2) continue;
      final paint = Paint()
        ..color = Color(stroke.colorValue)
        ..strokeCap = stroke.tool == DrawingToolType.marker
            ? StrokeCap.square
            : StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (stroke.points.length == 2) {
        paint.style = PaintingStyle.stroke;
        paint.strokeWidth = stroke.strokeWidth;
        canvas.drawPoints(ui.PointMode.points, [
          Offset(stroke.points[0], stroke.points[1]),
        ], paint);
        continue;
      }

      if (stroke.tool == DrawingToolType.fountainPen) {
        paint.style = PaintingStyle.stroke;
        paint.strokeCap = StrokeCap.round;
        paint.strokeJoin = StrokeJoin.round;

        double curW = stroke.strokeWidth;
        for (int i = 0; i < stroke.points.length - 2; i += 2) {
          final p0 = Offset(stroke.points[i], stroke.points[i + 1]);
          final p1 = Offset(stroke.points[i + 2], stroke.points[i + 3]);
          final dist = (p1 - p0).distance;
          final targetW =
              (stroke.strokeWidth * (1.3 - (dist / 16.0).clamp(0.0, 0.9)))
                  .clamp(stroke.strokeWidth * 0.4, stroke.strokeWidth * 1.3);
          curW = curW * 0.6 + targetW * 0.4;
          paint.strokeWidth = curW;
          canvas.drawLine(p0, p1, paint);
        }
        continue;
      }

      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = stroke.strokeWidth;
      final path = Path()..moveTo(stroke.points[0], stroke.points[1]);
      for (int i = 2; i < stroke.points.length; i += 2) {
        path.lineTo(stroke.points[i], stroke.points[i + 1]);
      }
      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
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

  static Future<ExportedNotePayload> exportNote({
    required String title,
    required List<NoteBlock> blocks,
    List<String> labels = const [],
    DateTime? timestamp,
    Future<Uint8List> Function(String blobId)? loadBlobBytes,
  }) async {
    final attachmentEntries = <String, _AttachmentExportEntry>{};
    final drawingEntries = <String, _AttachmentExportEntry>{};
    final usedFileNames = <String>{};

    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (block.type == NoteBlockType.attachment && block.attachment != null) {
        final att = block.attachment!;
        Uint8List? bytes;
        if (att.blobId.isNotEmpty) {
          final loader = loadBlobBytes;
          if (loader != null) {
            try {
              bytes = await loader(att.blobId);
            } catch (_) {}
          }
        }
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
      } else if (block.type == NoteBlockType.drawing && block.drawing != null) {
        final drawing = block.drawing!;
        if (drawing.strokes.isEmpty) continue;

        final pngBytes = await _renderDrawingToPng(drawing);
        if (pngBytes == null || pngBytes.isEmpty) continue;

        var fileName = 'drawing_${i + 1}.png';
        if (usedFileNames.contains(fileName)) {
          var counter = 1;
          while (usedFileNames.contains('drawing_${i + 1}_$counter.png')) {
            counter++;
          }
          fileName = 'drawing_${i + 1}_$counter.png';
        }
        usedFileNames.add(fileName);

        drawingEntries[drawing.id] = _AttachmentExportEntry(
          attachment: NoteAttachment(
            id: drawing.id,
            type: AttachmentType.drawing,
            name: fileName,
            blobId: '',
            mimeType: 'image/png',
          ),
          bytes: pngBytes,
          fileName: fileName,
          relativePath: 'attachments/$fileName',
        );
      }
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
          final drawing = block.drawing;
          if (drawing != null && drawingEntries.containsKey(drawing.id)) {
            final entry = drawingEntries[drawing.id]!;
            buffer.writeln('![Drawing](${entry.relativePath})');
          } else {
            final strokeCount = block.drawing?.strokes.length ?? 0;
            buffer.writeln('*[Drawing ($strokeCount strokes)]*');
          }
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
            final bytesLength = entry?.bytes.length;
            final size = att.sizeBytes ?? bytesLength;
            final sizeText = size != null ? ' (${formatFileSize(size)})' : '';
            if (att.isImage) {
              buffer.writeln('![$displayName]($linkPath)');
            } else if (att.isAudio) {
              buffer.writeln('<audio controls src="$linkPath"></audio>\n');
              buffer.writeln('[$displayName$sizeText]($linkPath)');
            } else {
              buffer.writeln('[$displayName$sizeText]($linkPath)');
            }
          } else {
            final fallback = att.name.isNotEmpty ? att.name : 'Attachment';
            buffer.writeln('*[$fallback]*');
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
    final effectiveTimestamp = timestamp ?? DateTime.now();
    final baseSlug = ExportFilenameFormatter.formatNoteBaseName(
      title,
      effectiveTimestamp,
    );

    final allFileEntries = [
      ...attachmentEntries.values,
      ...drawingEntries.values,
    ];

    // 3. Package output
    if (allFileEntries.isEmpty) {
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

      for (final entry in allFileEntries) {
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

  static Future<ExportedNotePayload> exportAllNotes({
    required List<dynamic> notes,
    DateTime? timestamp,
  }) async {
    final effectiveTimestamp = timestamp ?? DateTime.now();
    final archive = Archive();
    final usedBaseNames = <String>{};

    for (final note in notes) {
      final title = note.title as String;
      final blocks = note.blocks as List<NoteBlock>;
      final labels = note.labels as List<String>;
      final noteDate = note.updatedAt as DateTime?;

      var baseSlug = ExportFilenameFormatter.formatNoteBaseName(
        title,
        noteDate ?? effectiveTimestamp,
      );
      if (usedBaseNames.contains(baseSlug)) {
        var counter = 1;
        while (usedBaseNames.contains('${baseSlug}_$counter')) {
          counter++;
        }
        baseSlug = '${baseSlug}_$counter';
      }
      usedBaseNames.add(baseSlug);

      final payload = await exportNote(
        title: title,
        blocks: blocks,
        labels: labels,
        timestamp: noteDate ?? effectiveTimestamp,
      );

      if (!payload.isZip) {
        archive.addFile(
          ArchiveFile('$baseSlug.md', payload.bytes.length, payload.bytes),
        );
      } else {
        final innerArchive = ZipDecoder().decodeBytes(payload.bytes);
        for (final file in innerArchive.files) {
          if (file.isFile) {
            final path = file.name.startsWith('attachments/')
                ? 'attachments/${baseSlug}_${file.name.substring(12)}'
                : '$baseSlug.md';
            final content = file.content as List<int>;
            if (path == '$baseSlug.md' && file.name.endsWith('.md')) {
              var mdText = utf8.decode(content, allowMalformed: true);
              mdText = mdText.replaceAll(
                'attachments/',
                'attachments/${baseSlug}_',
              );
              final reEncoded = Uint8List.fromList(utf8.encode(mdText));
              archive.addFile(ArchiveFile(path, reEncoded.length, reEncoded));
            } else {
              archive.addFile(ArchiveFile(path, content.length, content));
            }
          }
        }
      }
    }

    final dateStr = ExportFilenameFormatter.formatTimestamp(effectiveTimestamp);
    final fileName = 'sensus-export-$dateStr.zip';
    final zipData = ZipEncoder().encode(archive);
    final zipBytes = Uint8List.fromList(zipData);

    return ExportedNotePayload(
      fileName: fileName,
      mimeType: 'application/zip',
      bytes: zipBytes,
      isZip: true,
      markdown: '',
    );
  }
}
