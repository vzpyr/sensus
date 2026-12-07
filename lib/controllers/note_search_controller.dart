import 'package:flutter/material.dart';

import '../models/note_block.dart';
import '../utils/rich_markdown_codec.dart';

enum NoteSearchTargetType {
  title,
  text,
  checklist,
  tableHeader,
  tableCell,
  code,
  attachment,
  linkPreview,
}

class NoteSearchMatch {
  final int globalIndex;
  final NoteSearchTargetType targetType;
  final String blockId;
  final String? subId;
  final TextRange range;

  const NoteSearchMatch({
    required this.globalIndex,
    required this.targetType,
    required this.blockId,
    this.subId,
    required this.range,
  });
}

class NoteSearchController extends ChangeNotifier {
  String _searchQuery = '';
  final List<NoteSearchMatch> _matches = [];
  int _currentMatchIndex = -1;
  ValueChanged<NoteSearchMatch>? onActiveMatchChanged;

  String get searchQuery => _searchQuery;
  List<NoteSearchMatch> get matches => List.unmodifiable(_matches);
  int get matchCount => _matches.length;
  int get currentMatchIndex => _currentMatchIndex;
  bool get hasMatches => _matches.isNotEmpty;
  NoteSearchMatch? get currentMatch =>
      _currentMatchIndex >= 0 && _currentMatchIndex < _matches.length
      ? _matches[_currentMatchIndex]
      : null;

  void setSearchQuery(
    String query, {
    required String title,
    required List<NoteBlock> blocks,
  }) {
    _searchQuery = query;
    _rebuildMatches(title: title, blocks: blocks);
    notifyListeners();
  }

  void updateDocument({
    required String title,
    required List<NoteBlock> blocks,
  }) {
    if (_searchQuery.trim().isEmpty) return;
    _rebuildMatches(title: title, blocks: blocks);
    notifyListeners();
  }

  void _rebuildMatches({
    required String title,
    required List<NoteBlock> blocks,
  }) {
    _matches.clear();
    final trimmed = _searchQuery.trim();
    if (trimmed.isEmpty) {
      _currentMatchIndex = -1;
      return;
    }

    final lowerQuery = trimmed.toLowerCase();
    int globalIdx = 0;

    void scanTarget(
      String text,
      NoteSearchTargetType type,
      String blockId, [
      String? subId,
    ]) {
      if (text.isEmpty) return;
      final lowerText = text.toLowerCase();
      int startIndex = 0;
      while (startIndex < lowerText.length) {
        final found = lowerText.indexOf(lowerQuery, startIndex);
        if (found == -1) break;
        _matches.add(
          NoteSearchMatch(
            globalIndex: globalIdx++,
            targetType: type,
            blockId: blockId,
            subId: subId,
            range: TextRange(start: found, end: found + lowerQuery.length),
          ),
        );
        startIndex = found + lowerQuery.length;
      }
    }

    scanTarget(title, NoteSearchTargetType.title, 'title');

    for (final block in blocks) {
      switch (block.type) {
        case NoteBlockType.text:
          scanTarget(
            RichMarkdownCodec.decode(block.text).cleanText,
            NoteSearchTargetType.text,
            block.id,
          );
          for (var i = 0; i < block.linkPreviews.length; i++) {
            final preview = block.linkPreviews[i];
            if (preview.isDismissed) continue;
            scanTarget(
              preview.title,
              NoteSearchTargetType.linkPreview,
              block.id,
              'preview_${i}_title',
            );
            scanTarget(
              preview.url,
              NoteSearchTargetType.linkPreview,
              block.id,
              'preview_${i}_url',
            );
            if (preview.description != null) {
              scanTarget(
                preview.description!,
                NoteSearchTargetType.linkPreview,
                block.id,
                'preview_${i}_desc',
              );
            }
          }
          break;
        case NoteBlockType.checklist:
          for (final item in block.checklist) {
            scanTarget(
              item.text,
              NoteSearchTargetType.checklist,
              block.id,
              item.id,
            );
          }
          break;
        case NoteBlockType.table:
          if (block.table != null) {
            for (int col = 0; col < block.table!.headers.length; col++) {
              scanTarget(
                block.table!.headers[col],
                NoteSearchTargetType.tableHeader,
                block.id,
                'h_$col',
              );
            }
            for (int row = 0; row < block.table!.rows.length; row++) {
              final r = block.table!.rows[row];
              for (int col = 0; col < r.length; col++) {
                scanTarget(
                  r[col],
                  NoteSearchTargetType.tableCell,
                  block.id,
                  'c_${row}_$col',
                );
              }
            }
          }
          break;
        case NoteBlockType.attachment:
          if (block.attachment != null) {
            scanTarget(
              block.attachment!.name,
              NoteSearchTargetType.attachment,
              block.id,
              block.attachment!.id,
            );
          }
          break;
        case NoteBlockType.drawing:
          break;
        case NoteBlockType.code:
          if (block.codeBlock != null) {
            scanTarget(
              block.codeBlock!.code,
              NoteSearchTargetType.code,
              block.id,
              block.codeBlock!.id,
            );
          }
          break;
      }
    }

    if (_matches.isNotEmpty) {
      if (_currentMatchIndex < 0 || _currentMatchIndex >= _matches.length) {
        _currentMatchIndex = 0;
      }
      onActiveMatchChanged?.call(_matches[_currentMatchIndex]);
    } else {
      _currentMatchIndex = -1;
    }
  }

  void nextMatch() {
    if (_matches.isEmpty) return;
    _currentMatchIndex = (_currentMatchIndex + 1) % _matches.length;
    notifyListeners();
    onActiveMatchChanged?.call(_matches[_currentMatchIndex]);
  }

  void previousMatch() {
    if (_matches.isEmpty) return;
    _currentMatchIndex =
        (_currentMatchIndex - 1 + _matches.length) % _matches.length;
    notifyListeners();
    onActiveMatchChanged?.call(_matches[_currentMatchIndex]);
  }

  void clearSearch() {
    _searchQuery = '';
    _matches.clear();
    _currentMatchIndex = -1;
    notifyListeners();
  }

  TextRange? activeMatchFor(String blockId, [String? subId]) {
    final active = currentMatch;
    if (active == null) return null;
    if (active.blockId == blockId && active.subId == subId) {
      return active.range;
    }
    return null;
  }

  bool isTargetActive(String blockId, [String? subId]) {
    final active = currentMatch;
    if (active == null) return false;
    return active.blockId == blockId && active.subId == subId;
  }
}
