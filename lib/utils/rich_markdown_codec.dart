import '../models/format_state.dart';

bool _isHorizontalWhitespace(int codeUnit) =>
    codeUnit == 0x20 || codeUnit == 0x09;

class ParsedDocument {
  final String cleanText;
  final List<Set<InlineFormat>> charFormats;
  final List<HeadingLevel> lineHeadings;

  const ParsedDocument({
    required this.cleanText,
    required this.charFormats,
    required this.lineHeadings,
  });
}

class RichMarkdownCodec {
  static ParsedDocument decode(String markdown) {
    if (markdown.isEmpty) {
      return const ParsedDocument(
        cleanText: '',
        charFormats: [],
        lineHeadings: [HeadingLevel.normal],
      );
    }

    final rawLines = markdown.split('\n');
    final lineHeadings = <HeadingLevel>[];
    final cleanBuffer = StringBuffer();
    final charFormats = <Set<InlineFormat>>[];

    for (int lineIdx = 0; lineIdx < rawLines.length; lineIdx++) {
      String line = rawLines[lineIdx];

      if (line.startsWith('## ')) {
        lineHeadings.add(HeadingLevel.h2);
        line = line.substring(3);
      } else if (line.startsWith('# ')) {
        lineHeadings.add(HeadingLevel.h1);
        line = line.substring(2);
      } else {
        lineHeadings.add(HeadingLevel.normal);
      }

      final active = <InlineFormat>{};
      int i = 0;
      final len = line.length;

      while (i < len) {
        final char = line.codeUnitAt(i);
        final hasNext = i + 1 < len;
        final hasNextTwo = i + 2 < len;
        final hasNextThree = i + 3 < len;
        final isOpenUnderline =
            char == 0x3C &&
            hasNextTwo &&
            (line.codeUnitAt(i + 1) == 0x55 ||
                line.codeUnitAt(i + 1) == 0x75) &&
            line.codeUnitAt(i + 2) == 0x3E;
        final isCloseUnderline =
            char == 0x3C &&
            hasNextThree &&
            line.codeUnitAt(i + 1) == 0x2F &&
            (line.codeUnitAt(i + 2) == 0x55 ||
                line.codeUnitAt(i + 2) == 0x75) &&
            line.codeUnitAt(i + 3) == 0x3E;

        final isBulletMarker =
            char == 0x2A &&
            hasNext &&
            _isHorizontalWhitespace(line.codeUnitAt(i + 1)) &&
            line.substring(0, i).trim().isEmpty;

        if (char == 0x5C) {
          if (hasNext) {
            cleanBuffer.writeCharCode(line.codeUnitAt(i + 1));
            charFormats.add(Set<InlineFormat>.from(active));
            i += 2;
          } else {
            cleanBuffer.writeCharCode(char);
            charFormats.add(Set<InlineFormat>.from(active));
            i += 1;
          }
        } else if (isBulletMarker) {
          cleanBuffer.writeCharCode(char);
          charFormats.add(Set<InlineFormat>.from(active));
          i += 1;
        } else if (hasNext && line.codeUnitAt(i + 1) == 0x2A && char == 0x2A) {
          if (active.contains(InlineFormat.bold)) {
            active.remove(InlineFormat.bold);
          } else {
            active.add(InlineFormat.bold);
          }
          i += 2;
        } else if (hasNext && line.codeUnitAt(i + 1) == 0x7E && char == 0x7E) {
          if (active.contains(InlineFormat.strikethrough)) {
            active.remove(InlineFormat.strikethrough);
          } else {
            active.add(InlineFormat.strikethrough);
          }
          i += 2;
        } else if (isOpenUnderline) {
          active.add(InlineFormat.underline);
          i += 3;
        } else if (isCloseUnderline) {
          active.remove(InlineFormat.underline);
          i += 4;
        } else if (char == 0x2A) {
          if (active.contains(InlineFormat.italic)) {
            active.remove(InlineFormat.italic);
          } else {
            active.add(InlineFormat.italic);
          }
          i += 1;
        } else {
          cleanBuffer.writeCharCode(char);
          charFormats.add(Set<InlineFormat>.from(active));
          i += 1;
        }
      }

      if (lineIdx < rawLines.length - 1) {
        cleanBuffer.write('\n');
        charFormats.add(<InlineFormat>{});
      }
    }

    return ParsedDocument(
      cleanText: cleanBuffer.toString(),
      charFormats: charFormats,
      lineHeadings: lineHeadings.isEmpty ? [HeadingLevel.normal] : lineHeadings,
    );
  }

  static String encode({
    required String cleanText,
    required List<Set<InlineFormat>> charFormats,
    required List<HeadingLevel> lineHeadings,
  }) {
    if (cleanText.isEmpty) return '';

    final lines = cleanText.split('\n');
    final out = StringBuffer();
    int charIdx = 0;

    for (int lineIdx = 0; lineIdx < lines.length; lineIdx++) {
      final line = lines[lineIdx];
      final heading = lineIdx < lineHeadings.length
          ? lineHeadings[lineIdx]
          : HeadingLevel.normal;

      switch (heading) {
        case HeadingLevel.normal:
          break;
        case HeadingLevel.h1:
          out.write('# ');
          break;
        case HeadingLevel.h2:
          out.write('## ');
          break;
      }

      final active = <InlineFormat>[];

      for (int i = 0; i < line.length; i++) {
        final currentFormats = charIdx < charFormats.length
            ? charFormats[charIdx]
            : <InlineFormat>{};

        for (int a = active.length - 1; a >= 0; a--) {
          final fmt = active[a];
          if (!currentFormats.contains(fmt)) {
            out.write(fmt.close);
            active.removeAt(a);
          }
        }

        for (final fmt in InlineFormat.values) {
          if (currentFormats.contains(fmt) && !active.contains(fmt)) {
            out.write(fmt.open);
            active.add(fmt);
          }
        }

        _writeLiteral(
          out,
          line[i],
          lineStart: i == 0,
          isBulletMarker: _isBulletMarker(line, i),
        );
        charIdx++;
      }

      for (int a = active.length - 1; a >= 0; a--) {
        out.write(active[a].close);
      }

      charIdx++;

      if (lineIdx < lines.length - 1) {
        out.write('\n');
      }
    }

    return out.toString();
  }

  static String escapeText(String text) {
    if (text.isEmpty) return '';
    final out = StringBuffer();
    final lines = text.split('\n');
    for (var lineIdx = 0; lineIdx < lines.length; lineIdx++) {
      final line = lines[lineIdx];
      for (var i = 0; i < line.length; i++) {
        _writeLiteral(
          out,
          line[i],
          lineStart: i == 0,
          isBulletMarker: _isBulletMarker(line, i),
        );
      }
      if (lineIdx < lines.length - 1) {
        out.write('\n');
      }
    }
    return out.toString();
  }

  static bool _isBulletMarker(String line, int index) {
    if (index >= line.length || line[index] != '*') return false;
    if (index + 1 >= line.length ||
        !_isHorizontalWhitespace(line.codeUnitAt(index + 1))) {
      return false;
    }
    return line.substring(0, index).trim().isEmpty;
  }

  static void _writeLiteral(
    StringBuffer out,
    String char, {
    required bool lineStart,
    required bool isBulletMarker,
  }) {
    if (char == '\\' ||
        (char == '*' && !isBulletMarker) ||
        char == '~' ||
        char == '<' ||
        (lineStart && char == '#')) {
      out.write('\\');
    }
    out.write(char);
  }
}
