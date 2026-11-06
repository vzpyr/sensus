import 'package:uuid/uuid.dart';

import '../models/note.dart';
import '../utils/file_name_sanitizer.dart';

class MarkdownImporter {
  static const int maxImportedTitleChars = maxSlugBaseNameChars;

  static (String, String) parse(String input) {
    var text = input;
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    final lines = text.split('\n');
    var idx = 0;
    while (idx < lines.length && lines[idx].trim().isEmpty) {
      idx++;
    }
    if (idx < lines.length) {
      final firstLine = lines[idx];
      if (firstLine.startsWith('# ')) {
        var title = firstLine.substring(2).trim();
        if (title.length > maxImportedTitleChars) {
          title = title.substring(0, maxImportedTitleChars).trim();
        }
        idx++;
        while (idx < lines.length && lines[idx].trim().isEmpty) {
          idx++;
        }
        final content = lines.sublist(idx).join('\n');
        return (title, content);
      }
    }
    return ('', text.trim().isEmpty ? '' : text);
  }

  static String titleFromFileName(String fileName) {
    final ext = extensionOf(fileName);
    final base = ext == null
        ? fileName
        : fileName.substring(0, fileName.length - ext.length - 1);
    return sanitizeFileName(base, fallback: '');
  }

  static Note createNoteFromMarkdown({
    required String markdown,
    String? fallbackTitle,
  }) {
    final (title, content) = parse(markdown);
    final effectiveTitle = title.isNotEmpty
        ? title
        : titleFromFileName(fallbackTitle ?? '');
    final now = DateTime.now().toUtc();
    return Note(
      id: const Uuid().v4(),
      title: effectiveTitle,
      content: content,
      createdAt: now,
      updatedAt: now,
    );
  }
}
