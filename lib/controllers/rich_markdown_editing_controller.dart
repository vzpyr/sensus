import 'package:flutter/material.dart';

import '../models/format_state.dart';
import '../models/note_editor_snapshot.dart';
import '../utils/link_detector.dart';
import '../utils/rich_markdown_codec.dart';

bool isWhitespaceChar(int codeUnit) =>
    codeUnit == 0x20 ||
    codeUnit == 0x09 ||
    codeUnit == 0x0A ||
    codeUnit == 0x0D;

int _formatToMask(Iterable<InlineFormat> formats) {
  int mask = 0;
  for (final f in formats) {
    switch (f) {
      case InlineFormat.bold:
        mask |= 1;
        break;
      case InlineFormat.italic:
        mask |= 2;
        break;
      case InlineFormat.underline:
        mask |= 4;
        break;
      case InlineFormat.strikethrough:
        mask |= 8;
        break;
    }
  }
  return mask;
}

final List<Set<InlineFormat>> _canonicalFormats = List.generate(16, (mask) {
  final set = <InlineFormat>{};
  if ((mask & 1) != 0) set.add(InlineFormat.bold);
  if ((mask & 2) != 0) set.add(InlineFormat.italic);
  if ((mask & 4) != 0) set.add(InlineFormat.underline);
  if ((mask & 8) != 0) set.add(InlineFormat.strikethrough);
  return Set<InlineFormat>.unmodifiable(set);
});

Set<InlineFormat> _canonicalFormat(Iterable<InlineFormat> formats) {
  return _canonicalFormats[_formatToMask(formats)];
}

class RichMarkdownEditingController extends TextEditingController {
  final List<Set<InlineFormat>> _charFormats = [];
  final List<HeadingLevel> _lineHeadings = [];
  Set<InlineFormat> _activeTypingFormats = {};
  bool _hasExplicitTypingFormat = false;
  int _lastCursorOffset = -1;
  bool _isSettingInternal = false;
  NoteFormatState _formatState = const NoteFormatState();
  String _searchQuery = '';
  final List<TextRange> _searchMatches = [];
  int _currentMatchIndex = -1;

  final List<TextEditingValue> _undoStack = [];
  final List<TextEditingValue> _redoStack = [];
  static const int _maxHistorySize = 100;

  RichMarkdownEditingController({String? markdown}) {
    if (markdown != null && markdown.isNotEmpty) {
      final doc = RichMarkdownCodec.decode(markdown);
      for (final f in doc.charFormats) {
        _charFormats.add(_canonicalFormat(f));
      }
      _lineHeadings.addAll(doc.lineHeadings);
      _isSettingInternal = true;
      value = TextEditingValue(text: doc.cleanText);
      _isSettingInternal = false;
    } else {
      _lineHeadings.add(HeadingLevel.normal);
    }
    _syncLineHeadings();
    _updateFormatState();
    addListener(_updateFormatState);
    _pushHistory(value);
  }

  NoteFormatState get formatState => _formatState;

  String get searchQuery => _searchQuery;
  List<TextRange> get searchMatches => List.unmodifiable(_searchMatches);
  int get currentMatchIndex => _currentMatchIndex;

  void setSearchQuery(String query) {
    _searchQuery = query;
    _searchMatches.clear();
    _currentMatchIndex = -1;

    final trimmed = query.trim();
    if (trimmed.isNotEmpty && text.isNotEmpty) {
      final lowerText = text.toLowerCase();
      final lowerQuery = trimmed.toLowerCase();
      int startIndex = 0;
      while (startIndex < lowerText.length) {
        final found = lowerText.indexOf(lowerQuery, startIndex);
        if (found == -1) break;
        _searchMatches.add(
          TextRange(start: found, end: found + lowerQuery.length),
        );
        startIndex = found + lowerQuery.length;
      }

      if (_searchMatches.isNotEmpty) {
        _currentMatchIndex = 0;
        final m = _searchMatches[0];
        selection = TextSelection.collapsed(offset: m.end);
      }
    }
    notifyListeners();
  }

  void nextMatch() {
    if (_searchMatches.isEmpty) return;
    _currentMatchIndex = (_currentMatchIndex + 1) % _searchMatches.length;
    final m = _searchMatches[_currentMatchIndex];
    selection = TextSelection.collapsed(offset: m.end);
    notifyListeners();
  }

  void previousMatch() {
    if (_searchMatches.isEmpty) return;
    _currentMatchIndex =
        (_currentMatchIndex - 1 + _searchMatches.length) %
        _searchMatches.length;
    final m = _searchMatches[_currentMatchIndex];
    selection = TextSelection.collapsed(offset: m.end);
    notifyListeners();
  }

  void syncSearch({required String query, TextRange? activeRange}) {
    _searchQuery = query;
    _searchMatches.clear();
    _currentMatchIndex = -1;

    final trimmed = query.trim();
    if (trimmed.isNotEmpty && text.isNotEmpty) {
      final lowerText = text.toLowerCase();
      final lowerQuery = trimmed.toLowerCase();
      int startIndex = 0;
      while (startIndex < lowerText.length) {
        final found = lowerText.indexOf(lowerQuery, startIndex);
        if (found == -1) break;
        final range = TextRange(start: found, end: found + lowerQuery.length);
        _searchMatches.add(range);
        if (activeRange != null &&
            range.start == activeRange.start &&
            range.end == activeRange.end) {
          _currentMatchIndex = _searchMatches.length - 1;
        }
        startIndex = found + lowerQuery.length;
      }
    }
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _searchMatches.clear();
    _currentMatchIndex = -1;
    notifyListeners();
  }

  String? _cachedMarkdown;
  TextEditingValue? _cachedForValue;

  void _invalidateMarkdownCache() {
    _cachedMarkdown = null;
    _cachedForValue = null;
  }

  String toMarkdown() {
    final current = value;
    final cached = _cachedMarkdown;
    if (cached != null && _cachedForValue == current) {
      return cached;
    }
    _cachedMarkdown = RichMarkdownCodec.encode(
      cleanText: current.text,
      charFormats: _charFormats,
      lineHeadings: _lineHeadings,
    );
    _cachedForValue = current;
    return _cachedMarkdown!;
  }

  void loadMarkdown(String markdown) {
    final doc = RichMarkdownCodec.decode(markdown);
    _charFormats
      ..clear()
      ..addAll(doc.charFormats.map(_canonicalFormat));
    _lineHeadings
      ..clear()
      ..addAll(doc.lineHeadings);
    final offset =
        (selection.isValid ? selection.baseOffset : doc.cleanText.length).clamp(
          0,
          doc.cleanText.length,
        );
    _isSettingInternal = true;
    super.value = TextEditingValue(
      text: doc.cleanText,
      selection: TextSelection.collapsed(offset: offset),
    );
    _isSettingInternal = false;
    _syncLineHeadings();
    _updateFormatState();
    _invalidateMarkdownCache();
    notifyListeners();
  }

  void _syncLineHeadings() {
    final lineCount = text.split('\n').length;
    while (_lineHeadings.length < lineCount) {
      _lineHeadings.add(HeadingLevel.normal);
    }
    if (_lineHeadings.length > lineCount) {
      _lineHeadings.removeRange(lineCount, _lineHeadings.length);
    }
  }

  @override
  set value(TextEditingValue newValue) {
    _invalidateMarkdownCache();
    if (_isSettingInternal) {
      super.value = newValue;
      return;
    }

    String oldText = text;
    TextEditingValue processedValue = newValue;

    if (oldText != processedValue.text) {
      final selection = processedValue.selection;
      if (selection.isCollapsed && selection.baseOffset > 0) {
        final insertPos = selection.baseOffset - 1;
        if (insertPos <= oldText.length &&
            processedValue.text ==
                '${oldText.substring(0, insertPos)}\n${oldText.substring(insertPos)}') {
          final lineStart = oldText.lastIndexOf(
            '\n',
            insertPos == 0 ? 0 : insertPos - 1,
          );
          final actualLineStart = lineStart == -1 ? 0 : lineStart + 1;
          final continuation = _continueList(
            oldText: oldText,
            lineStart: actualLineStart,
            cursor: insertPos,
          );
          if (continuation != null) {
            processedValue = continuation;
          }
        }
      }
    }

    final newText = processedValue.text;

    if (oldText != newText) {
      int prefixLen = 0;
      final maxPrefix = oldText.length < newText.length
          ? oldText.length
          : newText.length;
      while (prefixLen < maxPrefix &&
          oldText[prefixLen] == newText[prefixLen]) {
        prefixLen++;
      }

      int suffixLen = 0;
      final maxSuffix =
          (oldText.length - prefixLen) < (newText.length - prefixLen)
          ? (oldText.length - prefixLen)
          : (newText.length - prefixLen);
      while (suffixLen < maxSuffix &&
          oldText[oldText.length - 1 - suffixLen] ==
              newText[newText.length - 1 - suffixLen]) {
        suffixLen++;
      }

      final deletedStart = prefixLen;
      final deletedEnd = oldText.length - suffixLen;
      final insertedStart = prefixLen;
      final insertedEnd = newText.length - suffixLen;
      final insertedCount = insertedEnd - insertedStart;

      if (deletedEnd > deletedStart && deletedStart < _charFormats.length) {
        final actualEnd = deletedEnd.clamp(deletedStart, _charFormats.length);
        _charFormats.removeRange(deletedStart, actualEnd);
      }

      if (insertedCount > 0) {
        final Set<InlineFormat> inheritFormat;
        if (_hasExplicitTypingFormat || _activeTypingFormats.isNotEmpty) {
          inheritFormat = _canonicalFormat(_activeTypingFormats);
        } else if (insertedStart > 0 &&
            insertedStart - 1 < _charFormats.length) {
          inheritFormat = _charFormats[insertedStart - 1];
        } else {
          inheritFormat = _canonicalFormats[0];
        }

        final safeInsert = insertedStart.clamp(0, _charFormats.length);
        _charFormats.insertAll(
          safeInsert,
          List<Set<InlineFormat>>.filled(insertedCount, inheritFormat),
        );
      }

      while (_charFormats.length < newText.length) {
        _charFormats.add(_canonicalFormats[0]);
      }
      if (_charFormats.length > newText.length) {
        _charFormats.removeRange(newText.length, _charFormats.length);
      }

      final oldLineCount = oldText.split('\n').length;
      final newLineCount = newText.split('\n').length;
      if (newLineCount != oldLineCount) {
        _syncLineHeadings();
      }
    }

    if (!_isSettingInternal && processedValue.text != text) {
      _pushHistory(value);
      _redoStack.clear();
    }
    super.value = processedValue;
  }

  TextEditingValue? _continueList({
    required String oldText,
    required int lineStart,
    required int cursor,
  }) {
    final lineEnd = oldText.indexOf('\n', cursor);
    final actualLineEnd = lineEnd == -1 ? oldText.length : lineEnd;
    final lineText = oldText.substring(lineStart, actualLineEnd);

    final bulletMatch = RegExp(r'^([ \t]*)([-*+•])([ \t]+)')
        .firstMatch(lineText);
    if (bulletMatch != null && cursor >= lineStart + bulletMatch.end) {
      final prefix = bulletMatch.group(0)!;
      final content = lineText.substring(bulletMatch.end);
      if (content.trim().isEmpty) {
        return TextEditingValue(
          text:
              '${oldText.substring(0, lineStart)}${oldText.substring(actualLineEnd)}',
          selection: TextSelection.collapsed(offset: lineStart),
        );
      }
      return TextEditingValue(
        text:
            '${oldText.substring(0, cursor)}\n$prefix${oldText.substring(cursor)}',
        selection: TextSelection.collapsed(offset: cursor + 1 + prefix.length),
      );
    }

    final orderedMatch = RegExp(r'^([ \t]*)(\d+)([.)])([ \t]+)')
        .firstMatch(lineText);
    if (orderedMatch != null && cursor >= lineStart + orderedMatch.end) {
      final number = int.parse(orderedMatch.group(2)!);
      final delimiter = orderedMatch.group(3)!;
      final spacing = orderedMatch.group(4)!;
      final indent = orderedMatch.group(1)!;
      final content = lineText.substring(orderedMatch.end);
      if (content.trim().isEmpty) {
        return TextEditingValue(
          text:
              '${oldText.substring(0, lineStart)}${oldText.substring(actualLineEnd)}',
          selection: TextSelection.collapsed(offset: lineStart),
        );
      }
      final prefix = '$indent${number + 1}$delimiter$spacing';
      return TextEditingValue(
        text:
            '${oldText.substring(0, cursor)}\n$prefix${oldText.substring(cursor)}',
        selection: TextSelection.collapsed(offset: cursor + 1 + prefix.length),
      );
    }

    return null;
  }

  int _getLineIndexForOffset(int offset) {
    if (text.isEmpty || offset <= 0) return 0;
    final clamped = offset.clamp(0, text.length);
    return text.substring(0, clamped).split('\n').length - 1;
  }

  void _pushHistory(TextEditingValue state) {
    if (_undoStack.length >= _maxHistorySize) {
      _undoStack.removeAt(0);
    }
    _undoStack.add(state);
  }

  void _updateFormatState() {
    if (!selection.isValid) {
      _hasExplicitTypingFormat = false;
      _activeTypingFormats.clear();
      if (_formatState != const NoteFormatState()) {
        _formatState = const NoteFormatState();
        notifyListeners();
      }
      return;
    }

    final startOffset = selection.start;
    final endOffset = selection.isCollapsed
        ? selection.baseOffset
        : ((selection.end > selection.start &&
                  selection.end <= text.length &&
                  text[selection.end - 1] == '\n')
              ? selection.end - 1
              : selection.end);
    final startLine = _getLineIndexForOffset(startOffset);
    final endLine = _getLineIndexForOffset(endOffset);

    HeadingLevel heading = HeadingLevel.normal;
    if (startLine < _lineHeadings.length) {
      heading = _lineHeadings[startLine];
      for (int l = startLine; l <= endLine && l < _lineHeadings.length; l++) {
        if (_lineHeadings[l] != heading) {
          if (_lineHeadings[l] == HeadingLevel.h1 ||
              heading == HeadingLevel.h1) {
            heading = HeadingLevel.h1;
          } else if (_lineHeadings[l] == HeadingLevel.h2 ||
              heading == HeadingLevel.h2) {
            heading = HeadingLevel.h2;
          }
          break;
        }
      }
    }

    bool bold = false;
    bool italic = false;
    bool underline = false;
    bool strike = false;

    if (selection.isCollapsed) {
      final offset = selection.baseOffset;
      if (offset != _lastCursorOffset) {
        _lastCursorOffset = offset;
        _hasExplicitTypingFormat = false;
      }

      if (_hasExplicitTypingFormat) {
        bold = _activeTypingFormats.contains(InlineFormat.bold);
        italic = _activeTypingFormats.contains(InlineFormat.italic);
        underline = _activeTypingFormats.contains(InlineFormat.underline);
        strike = _activeTypingFormats.contains(InlineFormat.strikethrough);
      } else {
        Set<InlineFormat>? fmt;
        if (offset < _charFormats.length &&
            !isWhitespaceChar(text.codeUnitAt(offset))) {
          fmt = _charFormats[offset];
        } else if (offset > 0 &&
            offset - 1 < _charFormats.length &&
            !isWhitespaceChar(text.codeUnitAt(offset - 1))) {
          fmt = _charFormats[offset - 1];
        } else if (offset < _charFormats.length) {
          fmt = _charFormats[offset];
        } else if (offset > 0 && offset - 1 < _charFormats.length) {
          fmt = _charFormats[offset - 1];
        }

        if (fmt != null) {
          bold = fmt.contains(InlineFormat.bold);
          italic = fmt.contains(InlineFormat.italic);
          underline = fmt.contains(InlineFormat.underline);
          strike = fmt.contains(InlineFormat.strikethrough);
          _activeTypingFormats = Set<InlineFormat>.from(fmt);
        } else {
          _activeTypingFormats.clear();
        }
      }
    } else {
      _hasExplicitTypingFormat = false;
      final start = selection.start.clamp(0, _charFormats.length);
      final end = selection.end.clamp(0, _charFormats.length);

      if (start < end) {
        int nonWhitespaceCount = 0;
        int boldCount = 0;
        int italicCount = 0;
        int underlineCount = 0;
        int strikeCount = 0;

        for (int i = start; i < end; i++) {
          final isWhitespace =
              i < text.length && isWhitespaceChar(text.codeUnitAt(i));
          if (!isWhitespace) {
            nonWhitespaceCount++;
            final f = _charFormats[i];
            if (f.contains(InlineFormat.bold)) boldCount++;
            if (f.contains(InlineFormat.italic)) italicCount++;
            if (f.contains(InlineFormat.underline)) underlineCount++;
            if (f.contains(InlineFormat.strikethrough)) strikeCount++;
          }
        }

        if (nonWhitespaceCount > 0) {
          bold = boldCount > 0;
          italic = italicCount > 0;
          underline = underlineCount > 0;
          strike = strikeCount > 0;
        } else {
          for (int i = start; i < end; i++) {
            final f = _charFormats[i];
            if (f.contains(InlineFormat.bold)) bold = true;
            if (f.contains(InlineFormat.italic)) italic = true;
            if (f.contains(InlineFormat.underline)) underline = true;
            if (f.contains(InlineFormat.strikethrough)) strike = true;
          }
        }
      }
    }

    final newState = NoteFormatState(
      isBold: bold,
      isItalic: italic,
      isUnderline: underline,
      isStrikethrough: strike,
      headingLevel: heading,
    );

    if (newState != _formatState) {
      _formatState = newState;
      notifyListeners();
    }
  }

  void _toggleFormat(InlineFormat format) {
    if (selection.isValid && !selection.isCollapsed) {
      final start = selection.start.clamp(0, _charFormats.length);
      final end = selection.end.clamp(0, _charFormats.length);
      if (start < end) {
        bool allHaveFormat = true;
        int nonWhitespaceCount = 0;
        for (int i = start; i < end; i++) {
          final isWhitespace =
              i < text.length && isWhitespaceChar(text.codeUnitAt(i));
          if (!isWhitespace) {
            nonWhitespaceCount++;
            if (!_charFormats[i].contains(format)) {
              allHaveFormat = false;
            }
          }
        }
        if (nonWhitespaceCount == 0) {
          allHaveFormat = false;
        }

        final bit = _formatToMask([format]);
        for (int i = start; i < end; i++) {
          final currentMask = _formatToMask(_charFormats[i]);
          final nextMask = allHaveFormat
              ? (currentMask & ~bit)
              : (currentMask | bit);
          _charFormats[i] = _canonicalFormats[nextMask];
        }
      }
    } else {
      if (_activeTypingFormats.contains(format)) {
        _activeTypingFormats.remove(format);
      } else {
        _activeTypingFormats.add(format);
      }
      _hasExplicitTypingFormat = true;
    }

    _updateFormatState();
    value = value.copyWith(selection: selection);
  }

  void toggleBold() => _toggleFormat(InlineFormat.bold);

  void toggleItalic() => _toggleFormat(InlineFormat.italic);

  void toggleUnderline() => _toggleFormat(InlineFormat.underline);

  void toggleStrikethrough() => _toggleFormat(InlineFormat.strikethrough);

  void setHeadingLevel(HeadingLevel level) {
    final startOffset = selection.isValid ? selection.start : 0;
    final endOffset = (!selection.isValid || selection.isCollapsed)
        ? startOffset
        : ((selection.end > selection.start &&
                  selection.end <= text.length &&
                  text[selection.end - 1] == '\n')
              ? selection.end - 1
              : selection.end);
    final startLine = _getLineIndexForOffset(startOffset);
    final endLine = _getLineIndexForOffset(endOffset);

    _syncLineHeadings();
    for (int l = startLine; l <= endLine && l < _lineHeadings.length; l++) {
      _lineHeadings[l] = level;
    }
    _updateFormatState();
    value = value.copyWith(selection: selection);
  }

  bool get canUndo => _undoStack.length > 1;

  bool get canRedo => _redoStack.isNotEmpty;

  void undo() {
    if (!canUndo) return;
    _redoStack.add(_undoStack.removeLast());
    final previous = _undoStack.last;
    _isSettingInternal = true;
    super.value = previous;
    _isSettingInternal = false;
  }

  void redo() {
    if (!canRedo) return;
    final next = _redoStack.removeLast();
    _undoStack.add(next);
    _isSettingInternal = true;
    super.value = next;
    _isSettingInternal = false;
  }

  TextControllerSnapshot takeSnapshot() {
    return TextControllerSnapshot(
      blockId: '',
      text: text,
      selection: selection,
      charFormats: List<Set<InlineFormat>>.from(_charFormats),
      lineHeadings: List<HeadingLevel>.from(_lineHeadings),
      activeTypingFormats: Set<InlineFormat>.from(_activeTypingFormats),
      hasExplicitTypingFormat: _hasExplicitTypingFormat,
      searchQuery: _searchQuery,
      searchMatches: List<TextRange>.from(_searchMatches),
      currentMatchIndex: _currentMatchIndex,
    );
  }

  void restoreSnapshot(TextControllerSnapshot snapshot) {
    _isSettingInternal = true;
    _charFormats.clear();
    for (final f in snapshot.charFormats) {
      _charFormats.add(_canonicalFormat(f));
    }
    _lineHeadings.clear();
    _lineHeadings.addAll(snapshot.lineHeadings);
    _activeTypingFormats.clear();
    _activeTypingFormats.addAll(snapshot.activeTypingFormats);
    _hasExplicitTypingFormat = snapshot.hasExplicitTypingFormat;
    _searchQuery = snapshot.searchQuery;
    _searchMatches.clear();
    _searchMatches.addAll(snapshot.searchMatches);
    _currentMatchIndex = snapshot.currentMatchIndex;
    super.value = TextEditingValue(
      text: snapshot.text,
      selection: snapshot.selection,
      composing: TextRange.empty,
    );
    _isSettingInternal = false;
    _updateFormatState();
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (text.isEmpty) {
      return TextSpan(text: '', style: style);
    }

    final theme = Theme.of(context);
    final baseStyle = style ?? theme.textTheme.bodyLarge ?? const TextStyle();
    final links = LinkDetector.findLinks(text);
    final linkMask = List<bool>.filled(text.length, false);
    for (final link in links) {
      for (
        var linkIndex = link.start;
        linkIndex < link.end && linkIndex < text.length;
        linkIndex++
      ) {
        linkMask[linkIndex] = true;
      }
    }
    final lines = text.split('\n');
    final lineSpans = <InlineSpan>[];
    int charIdx = 0;

    for (int lineIdx = 0; lineIdx < lines.length; lineIdx++) {
      final line = lines[lineIdx];
      final heading = lineIdx < _lineHeadings.length
          ? _lineHeadings[lineIdx]
          : HeadingLevel.normal;

      TextStyle lineStyle = baseStyle;
      switch (heading) {
        case HeadingLevel.normal:
          lineStyle = baseStyle;
          break;
        case HeadingLevel.h1:
          lineStyle = (theme.textTheme.headlineSmall ?? baseStyle).copyWith(
            color: theme.colorScheme.onSurface,
          );
          break;
        case HeadingLevel.h2:
          lineStyle = (theme.textTheme.titleLarge ?? baseStyle).copyWith(
            color: theme.colorScheme.onSurface,
          );
          break;
      }

      int start = 0;
      while (start < line.length) {
        final currentGlobalIdx = charIdx + start;
        final currentFormats = currentGlobalIdx < _charFormats.length
            ? _charFormats[currentGlobalIdx]
            : <InlineFormat>{};
        final currentMatchStatus = _getSearchMatchStatus(currentGlobalIdx);
        final currentIsLink =
            currentGlobalIdx < linkMask.length && linkMask[currentGlobalIdx];

        int end = start + 1;
        while (end < line.length) {
          final nextGlobalIdx = charIdx + end;
          final nextFormats = nextGlobalIdx < _charFormats.length
              ? _charFormats[nextGlobalIdx]
              : <InlineFormat>{};
          final nextMatchStatus = _getSearchMatchStatus(nextGlobalIdx);
          final nextIsLink =
              nextGlobalIdx < linkMask.length && linkMask[nextGlobalIdx];

          if (!_areFormatSetsEqual(currentFormats, nextFormats) ||
              currentMatchStatus != nextMatchStatus ||
              currentIsLink != nextIsLink) {
            break;
          }
          end++;
        }

        final chunk = line.substring(start, end);
        final b = currentFormats.contains(InlineFormat.bold);
        final it = currentFormats.contains(InlineFormat.italic);
        final u = currentFormats.contains(InlineFormat.underline);
        final s = currentFormats.contains(InlineFormat.strikethrough);

        final decorations = <TextDecoration>[
          if (u || currentIsLink) TextDecoration.underline,
          if (s) TextDecoration.lineThrough,
        ];
        final decoration = decorations.isEmpty
            ? null
            : TextDecoration.combine(decorations);

        Color? highlightBg;
        Color? highlightFg;
        if (currentMatchStatus == 2) {
          highlightBg = theme.colorScheme.primary;
          highlightFg = theme.colorScheme.onPrimary;
        } else if (currentMatchStatus == 1) {
          highlightBg = theme.colorScheme.secondaryContainer;
          highlightFg = theme.colorScheme.onSecondaryContainer;
        }

        final chunkStyle = lineStyle.copyWith(
          fontWeight: b ? FontWeight.bold : lineStyle.fontWeight,
          fontStyle: it ? FontStyle.italic : lineStyle.fontStyle,
          decoration: decoration,
          backgroundColor: highlightBg ?? lineStyle.backgroundColor,
          color:
              highlightFg ??
              (currentIsLink ? theme.colorScheme.primary : lineStyle.color),
        );

        lineSpans.add(TextSpan(text: chunk, style: chunkStyle));
        start = end;
      }

      charIdx += line.length;

      if (lineIdx < lines.length - 1) {
        lineSpans.add(TextSpan(text: '\n', style: lineStyle));
        charIdx++;
      }
    }

    return TextSpan(children: lineSpans);
  }

  int _getSearchMatchStatus(int globalIdx) {
    if (_searchMatches.isEmpty) return 0;
    if (_currentMatchIndex >= 0 && _currentMatchIndex < _searchMatches.length) {
      final current = _searchMatches[_currentMatchIndex];
      if (globalIdx >= current.start && globalIdx < current.end) {
        return 2;
      }
    }
    int low = 0;
    int high = _searchMatches.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final m = _searchMatches[mid];
      if (globalIdx < m.start) {
        high = mid - 1;
      } else if (globalIdx >= m.end) {
        low = mid + 1;
      } else {
        return 1;
      }
    }
    return 0;
  }

  bool _areFormatSetsEqual(Set<InlineFormat> a, Set<InlineFormat> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }

  @override
  void dispose() {
    removeListener(_updateFormatState);
    super.dispose();
  }
}
