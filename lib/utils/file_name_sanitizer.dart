import 'dart:math' as math;

const String defaultSanitizedFileName = 'file';
const String defaultSlugBaseName = 'note';
const int maxFileNameChars = 255;
const int maxSlugBaseNameChars = 80;

const Map<String, String> _accentMap = {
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
  'ā': 'a',
  'ă': 'a',
  'ą': 'a',
  'ć': 'c',
  'ĉ': 'c',
  'č': 'c',
  'ď': 'd',
  'đ': 'd',
  'ē': 'e',
  'ĕ': 'e',
  'ė': 'e',
  'ę': 'e',
  'ě': 'e',
  'ĝ': 'g',
  'ğ': 'g',
  'ġ': 'g',
  'ģ': 'g',
  'ĥ': 'h',
  'ħ': 'h',
  'ĩ': 'i',
  'ī': 'i',
  'ĭ': 'i',
  'į': 'i',
  'ı': 'i',
  'ĵ': 'j',
  'ķ': 'k',
  'ĺ': 'l',
  'ļ': 'l',
  'ľ': 'l',
  'ł': 'l',
  'ń': 'n',
  'ņ': 'n',
  'ň': 'n',
  'ŋ': 'n',
  'ō': 'o',
  'ŏ': 'o',
  'ő': 'o',
  'ŕ': 'r',
  'ŗ': 'r',
  'ř': 'r',
  'ś': 's',
  'ŝ': 's',
  'š': 's',
  'ş': 's',
  'ţ': 't',
  'ť': 't',
  'ŧ': 't',
  'ũ': 'u',
  'ū': 'u',
  'ŭ': 'u',
  'ů': 'u',
  'ű': 'u',
  'ų': 'u',
  'ŵ': 'w',
  'ŷ': 'y',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
};

String _normalizeAccents(String text) {
  _accentMap.forEach((char, replacement) {
    if (text.contains(char)) {
      text = text.replaceAll(char, replacement);
    }
  });
  return text;
}

String sluggify(String text) {
  var str = text.trim().toLowerCase();
  str = _normalizeAccents(str);
  str = str.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  str = str.replaceAll(RegExp(r'-+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return str;
}

String slugBaseName(String text, {int maxChars = maxSlugBaseNameChars}) {
  var slug = sluggify(text);
  if (slug.length > maxChars) {
    slug = slug.substring(0, maxChars).replaceAll(RegExp(r'-+$'), '');
  }
  if (slug.isEmpty) {
    slug = defaultSlugBaseName;
  }
  return slug;
}

String sanitizeFileName(
  String name, {
  String fallback = defaultSanitizedFileName,
}) {
  var sanitized = name.trim().replaceAll(RegExp(r'[/\\:*?"<>|\x00-\x1F]'), '_');
  sanitized = sanitized
      .split('.')
      .map((segment) => segment.replaceAll(RegExp(r'^\.+|\.+$'), '').trim())
      .where((segment) => segment.isNotEmpty)
      .join('.');
  sanitized = sanitized.replaceAll(RegExp(r'\s+'), ' ');
  if (sanitized.isEmpty) return fallback;
  if (sanitized.length > maxFileNameChars) {
    final dot = sanitized.lastIndexOf('.');
    if (dot > 0) {
      final extension = sanitized.substring(dot + 1);
      var base = sanitized.substring(0, dot);
      base = base
          .substring(0, math.max(0, maxFileNameChars - extension.length - 1))
          .replaceAll(RegExp(r'\s+$'), '');
      if (base.isEmpty) return fallback;
      sanitized = '$base.$extension';
    } else {
      sanitized = sanitized
          .substring(0, maxFileNameChars)
          .replaceAll(RegExp(r'\s+$'), '');
      if (sanitized.isEmpty) return fallback;
    }
  }
  if (sanitized == '.' || sanitized == '..') return fallback;
  return sanitized;
}

String sanitizeFileNameWithExtension(
  String name,
  String extension, {
  String fallback = defaultSanitizedFileName,
}) {
  final ext = extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
  var base = name.trim();
  if (ext.isNotEmpty && base.length > maxFileNameChars - ext.length - 1) {
    base = base.substring(0, maxFileNameChars - ext.length - 1);
  }
  final sanitized = sanitizeFileName(base, fallback: fallback);
  if (ext.isEmpty) return sanitized;
  return withExtension(sanitized, ext);
}

String? extensionOf(String? name) {
  final trimmed = name?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  final dot = trimmed.lastIndexOf('.');
  if (dot <= 0 || dot == trimmed.length - 1) return null;
  final ext = trimmed.substring(dot + 1);
  if (ext.contains(RegExp(r'[^a-zA-Z0-9]'))) return null;
  return ext;
}

String withExtension(String name, String extension) {
  if (extensionOf(name)?.toLowerCase() == extension.toLowerCase()) {
    return name;
  }
  final dot = name.lastIndexOf('.');
  final base = dot > 0 ? name.substring(0, dot) : name;
  return '$base.$extension';
}

String uniquifyName(String name, bool Function(String) isTaken) {
  if (!isTaken(name)) return name;
  final dot = name.lastIndexOf('.');
  final base = dot > 0 ? name.substring(0, dot) : name;
  final ext = dot > 0 ? name.substring(dot) : '';
  for (var counter = 1; ; counter++) {
    final candidate = '${base}_$counter$ext';
    if (!isTaken(candidate)) return candidate;
  }
}
