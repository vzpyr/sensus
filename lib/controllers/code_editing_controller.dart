import 'package:flutter/material.dart';

import '../utils/code_languages.dart';

class CodeEditingController extends TextEditingController {
  String _language;
  String _searchQuery = '';
  TextRange? _activeRange;
  bool _isTargetActive = false;

  CodeEditingController({super.text, String language = CodeLanguages.defaultId})
    : _language = CodeLanguages.normalize(language);

  String get language => _language;

  set language(String value) {
    final normalized = CodeLanguages.normalize(value);
    if (_language != normalized) {
      _language = normalized;
      notifyListeners();
    }
  }

  void updateSearchHighlight({
    required String query,
    TextRange? activeRange,
    bool isTargetActive = false,
  }) {
    if (_searchQuery != query ||
        _activeRange != activeRange ||
        _isTargetActive != isTargetActive) {
      _searchQuery = query;
      _activeRange = activeRange;
      _isTargetActive = isTargetActive;
      notifyListeners();
    }
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final theme = Theme.of(context);
    final highlighted = CodeLanguages.highlightToSpan(
      code: text,
      languageId: _language,
      brightness: theme.brightness,
      baseStyle: style,
    );

    final trimmedQuery = _searchQuery.trim();
    if (trimmedQuery.isEmpty || text.isEmpty) {
      if (highlighted != null) {
        return highlighted;
      }
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final segments = <({String text, TextStyle? style})>[];
    if (highlighted != null) {
      _collectLeafSegments(highlighted, style, segments);
    } else {
      segments.add((text: text, style: style));
    }

    final matchRanges = _findMatchRanges(text, trimmedQuery);
    if (matchRanges.isEmpty) {
      return highlighted ??
          super.buildTextSpan(
            context: context,
            style: style,
            withComposing: withComposing,
          );
    }

    final out = <InlineSpan>[];
    var segOffset = 0;
    var matchIdx = 0;

    for (final seg in segments) {
      final segStart = segOffset;
      final segEnd = segOffset + seg.text.length;
      segOffset = segEnd;
      var cursor = segStart;

      while (matchIdx < matchRanges.length &&
          matchRanges[matchIdx].end <= segStart) {
        matchIdx++;
      }

      var scanIdx = matchIdx;
      while (scanIdx < matchRanges.length &&
          matchRanges[scanIdx].start < segEnd) {
        final match = matchRanges[scanIdx];
        final overlapStart = match.start > cursor ? match.start : cursor;
        final overlapEnd = match.end < segEnd ? match.end : segEnd;

        if (overlapStart > cursor) {
          out.add(
            TextSpan(
              text: seg.text.substring(
                cursor - segStart,
                overlapStart - segStart,
              ),
              style: seg.style,
            ),
          );
        }

        if (overlapEnd > overlapStart) {
          final isActive =
              (_activeRange != null &&
                  match.start == _activeRange!.start &&
                  match.end == _activeRange!.end) ||
              (_isTargetActive && _activeRange == null);
          final baseSegStyle = seg.style ?? style ?? const TextStyle();
          out.add(
            TextSpan(
              text: seg.text.substring(
                overlapStart - segStart,
                overlapEnd - segStart,
              ),
              style: baseSegStyle.copyWith(
                backgroundColor: isActive
                    ? theme.colorScheme.primary
                    : theme.colorScheme.secondaryContainer,
                color: isActive
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSecondaryContainer,
              ),
            ),
          );
        }

        cursor = overlapEnd;
        if (match.end <= segEnd) {
          scanIdx++;
        } else {
          break;
        }
      }

      if (cursor < segEnd) {
        out.add(
          TextSpan(
            text: seg.text.substring(cursor - segStart),
            style: seg.style,
          ),
        );
      }
    }

    return TextSpan(style: style, children: out);
  }

  static void _collectLeafSegments(
    TextSpan span,
    TextStyle? parentStyle,
    List<({String text, TextStyle? style})> out,
  ) {
    final effectiveStyle = parentStyle?.merge(span.style) ?? span.style;
    if (span.text != null && span.text!.isNotEmpty) {
      out.add((text: span.text!, style: effectiveStyle));
    }
    if (span.children != null) {
      for (final child in span.children!) {
        if (child is TextSpan) {
          _collectLeafSegments(child, effectiveStyle, out);
        }
      }
    }
  }

  static List<TextRange> _findMatchRanges(String text, String query) {
    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final ranges = <TextRange>[];
    var start = 0;
    while (start < lowerText.length) {
      final found = lowerText.indexOf(lowerQuery, start);
      if (found == -1) break;
      ranges.add(TextRange(start: found, end: found + lowerQuery.length));
      start = found + lowerQuery.length;
    }
    return ranges;
  }
}
