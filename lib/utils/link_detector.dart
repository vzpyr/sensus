class DetectedLink {
  final String url;
  final int start;
  final int end;

  const DetectedLink({
    required this.url,
    required this.start,
    required this.end,
  });
}

abstract final class LinkDetector {
  static final RegExp _urlRegex = RegExp(
    r'https?://[^\s]+',
    caseSensitive: false,
  );

  static List<DetectedLink> findLinks(String text) {
    final links = <DetectedLink>[];
    for (final match in _urlRegex.allMatches(text)) {
      final raw = match.group(0)!;
      final url = _cleanUrl(raw);
      if (url == null) continue;
      links.add(
        DetectedLink(
          url: url,
          start: match.start,
          end: match.start + url.length,
        ),
      );
    }
    return links;
  }

  static DetectedLink? linkAt(String text, int offset) {
    for (final link in findLinks(text)) {
      if (offset >= link.start && offset <= link.end) {
        return link;
      }
    }
    return null;
  }

  static String? _cleanUrl(String raw) {
    var value = raw;
    while (value.isNotEmpty) {
      final last = value[value.length - 1];
      if ('.!,;?\'"'.contains(last)) {
        value = value.substring(0, value.length - 1);
        continue;
      }
      if (last == ')' && _count(value, ')') > _count(value, '(')) {
        value = value.substring(0, value.length - 1);
        continue;
      }
      if (last == ']' && _count(value, ']') > _count(value, '[')) {
        value = value.substring(0, value.length - 1);
        continue;
      }
      if (last == '}' && _count(value, '}') > _count(value, '{')) {
        value = value.substring(0, value.length - 1);
        continue;
      }
      break;
    }

    final parsed = Uri.tryParse(value);
    if (parsed == null ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      return null;
    }

    return value;
  }

  static int _count(String value, String char) {
    var count = 0;
    for (var i = 0; i < value.length; i++) {
      if (value[i] == char) count++;
    }
    return count;
  }
}
