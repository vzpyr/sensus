import 'package:uuid/uuid.dart';

import '../models/note.dart';

class MarkdownImporter {
  static (String title, String content) parse(String input) {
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
        final title = firstLine.substring(2).trim();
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

  static Note createNoteFromMarkdown({required String markdown}) {
    final (title, content) = parse(markdown);
    final now = DateTime.now().toUtc();
    return Note(
      id: const Uuid().v4(),
      title: title,
      content: content,
      createdAt: now,
      updatedAt: now,
    );
  }
}
