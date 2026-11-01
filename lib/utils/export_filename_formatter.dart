class ExportFilenameFormatter {
  static const Map<String, String> _accentMap = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'æ': 'ae',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ø': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'ß': 'ss',
  };

  static String sluggify(String text) {
    var str = text.trim().toLowerCase();
    _accentMap.forEach((char, replacement) {
      str = str.replaceAll(char, replacement);
    });
    str = str.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    str = str.replaceAll(RegExp(r'-+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    return str;
  }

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
    var slug = sluggify(title);
    if (slug.length > 80) {
      slug = slug.substring(0, 80).replaceAll(RegExp(r'-+$'), '');
    }
    if (slug.isNotEmpty) {
      return slug;
    }
    return formatTimestamp(timestamp);
  }

  static String formatNoteFilename(String title, [DateTime? timestamp]) {
    return '${formatNoteBaseName(title, timestamp)}.md';
  }

  static String formatZipFilename(String title, [DateTime? timestamp]) {
    return '${formatNoteBaseName(title, timestamp)}.zip';
  }
}
