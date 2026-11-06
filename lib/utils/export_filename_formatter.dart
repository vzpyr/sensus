export 'file_name_sanitizer.dart' show sluggify, slugBaseName;

import 'file_name_sanitizer.dart';

class ExportFilenameFormatter {
  static String formatTimestamp([DateTime? timestamp]) {
    final dt = timestamp ?? DateTime.now();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$y-$m-$d-$h$min$s';
  }

  static String formatNoteBaseName(String title, [DateTime? timestamp]) {
    return slugBaseName(title);
  }

  static String formatNoteFilename(String title, [DateTime? timestamp]) {
    return '${formatNoteBaseName(title, timestamp)}.md';
  }

  static String formatZipFilename(String title, [DateTime? timestamp]) {
    return '${formatNoteBaseName(title, timestamp)}.zip';
  }
}
