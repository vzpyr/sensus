import 'package:flutter/material.dart';

import '../models/format_state.dart';
import 'rich_markdown_codec.dart';

class MarkdownFormatter {
  static final RegExp _boldRegex = RegExp(r'\*\*(.+?)\*\*', dotAll: true);
  static final RegExp _italicRegex = RegExp(
    r'(?<!\*)\*(?!\*)(.+?)(?<!\*)\*(?!\*)',
    dotAll: true,
  );
  static final RegExp _underlineRegex = RegExp(
    r'<u>(.*?)<\/u>',
    caseSensitive: false,
    dotAll: true,
  );
  static final RegExp _strikeRegex = RegExp(r'~~(.+?)~~', dotAll: true);

  static (int, int) _getLineBounds(String text, int offset) {
    if (text.isEmpty) return (0, 0);
    final clamped = offset.clamp(0, text.length);
    final start = text.lastIndexOf('\n', clamped > 0 ? clamped - 1 : 0);
    final lineStart = start == -1 ? 0 : start + 1;
    final end = text.indexOf('\n', clamped);
    final lineEnd = end == -1 ? text.length : end;
    return (lineStart, lineEnd);
  }

  static HeadingLevel getHeadingLevel(String text, int offset) {
    if (text.isEmpty) return HeadingLevel.normal;
    final (start, end) = _getLineBounds(text, offset);
    final line = text.substring(start, end);
    if (line.startsWith('## ')) return HeadingLevel.h2;
    if (line.startsWith('# ')) return HeadingLevel.h1;
    return HeadingLevel.normal;
  }

  static TextEditingValue applyHeadingLevel({
    required String text,
    required TextSelection selection,
    required HeadingLevel targetLevel,
  }) {
    if (text.isEmpty && targetLevel == HeadingLevel.normal) {
      return TextEditingValue(text: text, selection: selection);
    }
    final offset = selection.isValid ? selection.start : 0;
    final (lineStart, lineEnd) = _getLineBounds(text, offset);
    final line = text.substring(lineStart, lineEnd);

    final String currentPrefix;
    if (line.startsWith('## ')) {
      currentPrefix = '## ';
    } else if (line.startsWith('# ')) {
      currentPrefix = '# ';
    } else {
      currentPrefix = '';
    }

    final String targetPrefix;
    switch (targetLevel) {
      case HeadingLevel.normal:
        targetPrefix = '';
        break;
      case HeadingLevel.h1:
        targetPrefix = '# ';
        break;
      case HeadingLevel.h2:
        targetPrefix = '## ';
        break;
    }

    if (currentPrefix == targetPrefix) {
      return TextEditingValue(text: text, selection: selection);
    }

    final content = line.substring(currentPrefix.length);
    final newLine = '$targetPrefix$content';
    final newText = text.replaceRange(lineStart, lineEnd, newLine);
    final delta = targetPrefix.length - currentPrefix.length;
    final newOffset = (offset + delta).clamp(
      lineStart + targetPrefix.length,
      lineStart + newLine.length,
    );

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }

  static bool _isOffsetInMatches(
    Iterable<RegExpMatch> matches,
    int openLen,
    int closeLen,
    int startOffset,
    int endOffset,
  ) {
    for (final m in matches) {
      final innerStart = m.start + openLen;
      final innerEnd = m.end - closeLen;
      if (startOffset == endOffset) {
        if (startOffset >= innerStart && startOffset <= innerEnd) {
          return true;
        }
      } else {
        if (startOffset >= innerStart && endOffset <= innerEnd) {
          return true;
        }
      }
    }
    return false;
  }

  static NoteFormatState getFormatState(String text, TextSelection selection) {
    if (!selection.isValid || text.isEmpty) {
      return const NoteFormatState();
    }
    final startOffset = selection.start.clamp(0, text.length);
    final endOffset = selection.end.clamp(0, text.length);

    final heading = getHeadingLevel(text, startOffset);
    final bold = _isOffsetInMatches(
      _boldRegex.allMatches(text),
      2,
      2,
      startOffset,
      endOffset,
    );
    final italic = _isOffsetInMatches(
      _italicRegex.allMatches(text),
      1,
      1,
      startOffset,
      endOffset,
    );
    final underline = _isOffsetInMatches(
      _underlineRegex.allMatches(text),
      3,
      4,
      startOffset,
      endOffset,
    );
    final strike = _isOffsetInMatches(
      _strikeRegex.allMatches(text),
      2,
      2,
      startOffset,
      endOffset,
    );

    return NoteFormatState(
      isBold: bold,
      isItalic: italic,
      isUnderline: underline,
      isStrikethrough: strike,
      headingLevel: heading,
    );
  }

  static RegExp _regexForFormat(InlineFormat format) {
    switch (format) {
      case InlineFormat.bold:
        return _boldRegex;
      case InlineFormat.italic:
        return _italicRegex;
      case InlineFormat.underline:
        return _underlineRegex;
      case InlineFormat.strikethrough:
        return _strikeRegex;
    }
  }

  static TextEditingValue toggleInlineFormat({
    required String text,
    required TextSelection selection,
    required InlineFormat format,
  }) {
    final regex = _regexForFormat(format);
    final openLen = format.open.length;
    final closeLen = format.close.length;

    if (!selection.isValid) {
      final newText = '$text${format.open}${format.close}';
      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: text.length + openLen),
      );
    }

    final selStart = selection.start.clamp(0, text.length);
    final selEnd = selection.end.clamp(0, text.length);

    RegExpMatch? enclosingMatch;
    for (final m in regex.allMatches(text)) {
      final innerStart = m.start + openLen;
      final innerEnd = m.end - closeLen;
      if (selStart == selEnd) {
        if (selStart >= innerStart && selStart <= innerEnd) {
          enclosingMatch = m;
          break;
        }
      } else {
        if ((selStart >= innerStart && selEnd <= innerEnd) ||
            (selStart == m.start && selEnd == m.end)) {
          enclosingMatch = m;
          break;
        }
      }
    }

    if (enclosingMatch != null) {
      final before = text.substring(0, enclosingMatch.start);
      final inner = text.substring(
        enclosingMatch.start + openLen,
        enclosingMatch.end - closeLen,
      );
      final after = text.substring(enclosingMatch.end);
      final newText = '$before$inner$after';

      final int newStart;
      final int newEnd;
      if (selStart == selEnd) {
        newStart = (selStart - openLen).clamp(
          enclosingMatch.start,
          enclosingMatch.start + inner.length,
        );
        newEnd = newStart;
      } else if (selStart == enclosingMatch.start &&
          selEnd == enclosingMatch.end) {
        newStart = enclosingMatch.start;
        newEnd = enclosingMatch.start + inner.length;
      } else {
        newStart = (selStart - openLen).clamp(
          enclosingMatch.start,
          enclosingMatch.start + inner.length,
        );
        newEnd = (selEnd - openLen).clamp(
          enclosingMatch.start,
          enclosingMatch.start + inner.length,
        );
      }

      return TextEditingValue(
        text: newText,
        selection: TextSelection(baseOffset: newStart, extentOffset: newEnd),
      );
    }

    if (selStart != selEnd) {
      final selectedText = text.substring(selStart, selEnd);
      final replacement = '${format.open}$selectedText${format.close}';
      final newText = text.replaceRange(selStart, selEnd, replacement);
      final newStart = selStart + openLen;
      final newEnd = newStart + selectedText.length;
      return TextEditingValue(
        text: newText,
        selection: TextSelection(baseOffset: newStart, extentOffset: newEnd),
      );
    } else {
      final replacement = '${format.open}${format.close}';
      final newText = text.replaceRange(selStart, selStart, replacement);
      final newOffset = selStart + openLen;
      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newOffset),
      );
    }
  }

  static TextSpan buildEditorSpans(
    String text,
    ThemeData theme,
    TextStyle? defaultStyle,
  ) {
    if (text.isEmpty) {
      return TextSpan(text: '', style: defaultStyle);
    }

    final baseStyle =
        defaultStyle ?? theme.textTheme.bodyLarge ?? const TextStyle();
    final markerStyle = baseStyle.copyWith(
      color: theme.colorScheme.outline,
      fontWeight: FontWeight.normal,
      fontStyle: FontStyle.normal,
      decoration: TextDecoration.none,
    );

    final lines = text.split('\n');
    final lineSpans = <InlineSpan>[];

    for (int lineIndex = 0; lineIndex < lines.length; lineIndex++) {
      final line = lines[lineIndex];

      TextStyle currentLineBaseStyle = baseStyle;
      int prefixLen = 0;
      if (line.startsWith('## ')) {
        prefixLen = 3;
        currentLineBaseStyle = (theme.textTheme.titleLarge ?? baseStyle)
            .copyWith(color: theme.colorScheme.onSurface);
      } else if (line.startsWith('# ')) {
        prefixLen = 2;
        currentLineBaseStyle = (theme.textTheme.headlineSmall ?? baseStyle)
            .copyWith(color: theme.colorScheme.onSurface);
      }

      final spansForThisLine = <InlineSpan>[];
      if (prefixLen > 0) {
        spansForThisLine.add(
          TextSpan(text: line.substring(0, prefixLen), style: markerStyle),
        );
      }

      final content = line.substring(prefixLen);
      if (content.isNotEmpty) {
        spansForThisLine.addAll(
          _parseLineContent(content, currentLineBaseStyle, markerStyle),
        );
      }

      lineSpans.addAll(spansForThisLine);
      if (lineIndex < lines.length - 1) {
        lineSpans.add(const TextSpan(text: '\n'));
      }
    }

    return TextSpan(children: lineSpans);
  }

  static final Map<String, TextSpan> _previewCache = {};

  static List<InlineSpan> _parseLineContent(
    String content,
    TextStyle baseStyle,
    TextStyle markerStyle,
  ) {
    if (!content.contains('*') &&
        !content.contains('~') &&
        !content.contains('<')) {
      return [TextSpan(text: content, style: baseStyle)];
    }
    final len = content.length;
    final isMarker = List<bool>.filled(len, false);
    final isBold = List<bool>.filled(len, false);
    final isItalic = List<bool>.filled(len, false);
    final isUnderline = List<bool>.filled(len, false);
    final isStrike = List<bool>.filled(len, false);

    void applyRange(
      Iterable<RegExpMatch> matches,
      int openLen,
      int closeLen,
      List<bool> targetList,
    ) {
      for (final m in matches) {
        for (int i = m.start; i < m.start + openLen && i < len; i++) {
          isMarker[i] = true;
        }
        for (int i = m.end - closeLen; i < m.end && i < len; i++) {
          isMarker[i] = true;
        }
        for (int i = m.start + openLen; i < m.end - closeLen && i < len; i++) {
          targetList[i] = true;
        }
      }
    }

    applyRange(_boldRegex.allMatches(content), 2, 2, isBold);
    applyRange(_italicRegex.allMatches(content), 1, 1, isItalic);
    applyRange(_underlineRegex.allMatches(content), 3, 4, isUnderline);
    applyRange(_strikeRegex.allMatches(content), 2, 2, isStrike);

    final spans = <InlineSpan>[];
    int start = 0;
    while (start < len) {
      final marker = isMarker[start];
      final b = isBold[start];
      final it = isItalic[start];
      final u = isUnderline[start];
      final s = isStrike[start];

      int end = start + 1;
      while (end < len &&
          isMarker[end] == marker &&
          isBold[end] == b &&
          isItalic[end] == it &&
          isUnderline[end] == u &&
          isStrike[end] == s) {
        end++;
      }

      final chunk = content.substring(start, end);
      if (marker) {
        spans.add(TextSpan(text: chunk, style: markerStyle));
      } else {
        TextDecoration? decoration;
        if (u && s) {
          decoration = TextDecoration.combine([
            TextDecoration.underline,
            TextDecoration.lineThrough,
          ]);
        } else if (u) {
          decoration = TextDecoration.underline;
        } else if (s) {
          decoration = TextDecoration.lineThrough;
        }

        final chunkStyle = baseStyle.copyWith(
          fontWeight: b ? FontWeight.bold : baseStyle.fontWeight,
          fontStyle: it ? FontStyle.italic : baseStyle.fontStyle,
          decoration: decoration,
        );
        spans.add(TextSpan(text: chunk, style: chunkStyle));
      }

      start = end;
    }

    return spans;
  }

  static TextSpan buildPreviewSpans(
    String text,
    ThemeData theme,
    TextStyle? defaultStyle,
  ) {
    if (text.isEmpty) {
      return TextSpan(text: '', style: defaultStyle);
    }

    final cacheKey =
        '$text:${theme.brightness.name}:${theme.colorScheme.onSurface.toARGB32()}:${defaultStyle?.color?.toARGB32()}';
    final cached = _previewCache[cacheKey];
    if (cached != null) {
      return cached;
    }

    final document = RichMarkdownCodec.decode(text);
    final baseStyle =
        defaultStyle ?? theme.textTheme.bodyMedium ?? const TextStyle();
    final lines = document.cleanText.split('\n');
    final lineSpans = <InlineSpan>[];
    int charIdx = 0;

    for (int lineIndex = 0; lineIndex < lines.length; lineIndex++) {
      final line = lines[lineIndex];
      final heading = lineIndex < document.lineHeadings.length
          ? document.lineHeadings[lineIndex]
          : HeadingLevel.normal;

      TextStyle lineStyle = baseStyle;
      switch (heading) {
        case HeadingLevel.normal:
          lineStyle = baseStyle;
          break;
        case HeadingLevel.h1:
          lineStyle = (theme.textTheme.titleLarge ?? baseStyle).copyWith(
            color: theme.colorScheme.onSurface,
          );
          break;
        case HeadingLevel.h2:
          lineStyle = (theme.textTheme.titleMedium ?? baseStyle).copyWith(
            color: theme.colorScheme.onSurface,
          );
          break;
      }

      int start = 0;
      while (start < line.length) {
        final currentFormats = charIdx + start < document.charFormats.length
            ? document.charFormats[charIdx + start]
            : <InlineFormat>{};

        int end = start + 1;
        while (end < line.length) {
          final nextFormats = charIdx + end < document.charFormats.length
              ? document.charFormats[charIdx + end]
              : <InlineFormat>{};
          if (!_setsEqual(currentFormats, nextFormats)) {
            break;
          }
          end++;
        }

        final chunk = line.substring(start, end);
        final b = currentFormats.contains(InlineFormat.bold);
        final it = currentFormats.contains(InlineFormat.italic);
        final u = currentFormats.contains(InlineFormat.underline);
        final s = currentFormats.contains(InlineFormat.strikethrough);

        TextDecoration? decoration;
        if (u && s) {
          decoration = TextDecoration.combine([
            TextDecoration.underline,
            TextDecoration.lineThrough,
          ]);
        } else if (u) {
          decoration = TextDecoration.underline;
        } else if (s) {
          decoration = TextDecoration.lineThrough;
        }

        lineSpans.add(
          TextSpan(
            text: chunk,
            style: lineStyle.copyWith(
              fontWeight: b ? FontWeight.bold : lineStyle.fontWeight,
              fontStyle: it ? FontStyle.italic : lineStyle.fontStyle,
              decoration: decoration,
            ),
          ),
        );
        start = end;
      }

      charIdx += line.length;

      if (lineIndex < lines.length - 1) {
        lineSpans.add(TextSpan(text: '\n', style: lineStyle));
        charIdx++;
      }
    }

    final result = TextSpan(children: lineSpans);
    if (_previewCache.length >= 300) {
      _previewCache.clear();
    }
    _previewCache[cacheKey] = result;
    return result;
  }

  static bool _setsEqual(Set<InlineFormat> a, Set<InlineFormat> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }
}
