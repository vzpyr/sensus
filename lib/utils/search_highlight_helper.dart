import 'package:flutter/material.dart';

TextSpan buildSearchHighlightedSpan({
  required String text,
  required String query,
  required ThemeData theme,
  TextStyle? style,
  TextRange? activeRange,
  bool isTargetActive = false,
}) {
  if (text.isEmpty) {
    return TextSpan(text: '', style: style);
  }

  final trimmed = query.trim();
  if (trimmed.isEmpty) {
    return TextSpan(text: text, style: style);
  }

  final lowerText = text.toLowerCase();
  final lowerQuery = trimmed.toLowerCase();
  final spans = <InlineSpan>[];
  int currentIndex = 0;

  while (currentIndex < text.length) {
    final matchStart = lowerText.indexOf(lowerQuery, currentIndex);
    if (matchStart == -1) {
      spans.add(TextSpan(text: text.substring(currentIndex), style: style));
      break;
    }

    if (matchStart > currentIndex) {
      spans.add(
        TextSpan(text: text.substring(currentIndex, matchStart), style: style),
      );
    }

    final matchEnd = matchStart + lowerQuery.length;
    final matchChunk = text.substring(matchStart, matchEnd);

    final bool isActive =
        (activeRange != null &&
            matchStart == activeRange.start &&
            matchEnd == activeRange.end) ||
        (isTargetActive && activeRange == null);

    final highlightStyle = (style ?? const TextStyle()).copyWith(
      backgroundColor: isActive
          ? theme.colorScheme.primary
          : theme.colorScheme.secondaryContainer,
      color: isActive
          ? theme.colorScheme.onPrimary
          : theme.colorScheme.onSecondaryContainer,
    );

    spans.add(TextSpan(text: matchChunk, style: highlightStyle));
    currentIndex = matchEnd;
  }

  return TextSpan(style: style, children: spans);
}

class SearchHighlightEditingController extends TextEditingController {
  String _searchQuery = '';
  TextRange? _activeRange;
  bool _isTargetActive = false;

  SearchHighlightEditingController({super.text});

  String get searchQuery => _searchQuery;
  TextRange? get activeRange => _activeRange;
  bool get isTargetActive => _isTargetActive;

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
    if (_searchQuery.trim().isEmpty || text.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final theme = Theme.of(context);
    return buildSearchHighlightedSpan(
      text: text,
      query: _searchQuery,
      theme: theme,
      style: style,
      activeRange: _activeRange,
      isTargetActive: _isTargetActive,
    );
  }
}

class SearchHighlightedText extends StatelessWidget {
  final String text;
  final String searchQuery;
  final TextRange? activeRange;
  final bool isTargetActive;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  const SearchHighlightedText({
    super.key,
    required this.text,
    required this.searchQuery,
    this.activeRange,
    this.isTargetActive = false,
    this.style,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final span = buildSearchHighlightedSpan(
      text: text,
      query: searchQuery,
      theme: theme,
      style: style,
      activeRange: activeRange,
      isTargetActive: isTargetActive,
    );

    return Text.rich(span, maxLines: maxLines, overflow: overflow);
  }
}
