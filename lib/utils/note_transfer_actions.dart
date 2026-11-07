import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../models/models.dart';
import '../repositories/notes_repository.dart';
import 'markdown_importer.dart';
import 'note_exporter.dart';

abstract final class NoteTransferActions {
  static Future<void> exportNote({
    required BuildContext context,
    required String title,
    required List<NoteBlock> blocks,
    required List<String> labels,
    required Future<Uint8List> Function(String blobId) loadBlobBytes,
    void Function(String message)? onShowMessage,
  }) async {
    try {
      final payload = await NoteExporter.exportNote(
        title: title,
        blocks: blocks,
        labels: labels,
        loadBlobBytes: loadBlobBytes,
      );

      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      final file = payload.toXFile();

      await SharePlatform.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [payload.fileName],
          subject: title.isNotEmpty ? title : null,
          sharePositionOrigin: origin,
        ),
      );
    } catch (error) {
      onShowMessage?.call('Failed to export note: $error');
    }
  }

  static Future<void> exportAllNotes({
    required BuildContext context,
    required List<Note> notes,
  }) async {
    if (notes.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No notes to export'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      final payload = await NoteExporter.exportAllNotes(notes: notes);
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      final file = payload.toXFile();
      await SharePlatform.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [payload.fileName],
          subject: 'Sensus Notes Export',
          sharePositionOrigin: origin,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to export notes: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  static Future<void> importMarkdownFiles({
    required BuildContext context,
    required NotesRepository repository,
  }) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['md'],
      );
      if (result.isEmpty) return;

      var importedCount = 0;
      for (final file in result) {
        try {
          final rawText = utf8.decode(
            await file.readAsBytes(),
            allowMalformed: true,
          );
          await repository.saveNote(
            MarkdownImporter.createNoteFromMarkdown(
              markdown: rawText,
              fallbackTitle: file.name,
            ),
          );
          importedCount++;
        } catch (_) {
          continue;
        }
      }

      if (!context.mounted) return;
      if (importedCount == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to import notes'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            importedCount == 1
                ? 'Imported 1 note'
                : 'Imported $importedCount notes',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to import notes: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
