import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/note_editor_snapshot.dart';
import '../models/note_block.dart';
import '../repositories/notes_repository.dart';

typedef StateCapture = void Function();

class NoteEditorHistory extends ChangeNotifier {
  NoteEditorHistory({
    required this.repository,
    int maxSize = 100,
    this.onCapture,
  }) : _maxSize = maxSize;

  final NotesRepository repository;
  final int _maxSize;
  final void Function()? onCapture;

  final List<NoteEditorSnapshot> _undoStack = [];
  final List<NoteEditorSnapshot> _redoStack = [];

  Timer? _captureDebounce;
  bool _isRestoring = false;

  bool get canUndo => _undoStack.length > 1;
  bool get canRedo => _redoStack.isNotEmpty;
  bool get isRestoring => _isRestoring;

  NoteEditorSnapshot? get currentSnapshot =>
      _undoStack.isNotEmpty ? _undoStack.last : null;

  void capture(StateCapture mutation) {
    if (_isRestoring) {
      mutation();
      return;
    }

    _captureDebounce?.cancel();
    _captureDebounce = Timer(const Duration(milliseconds: 300), () {
      _pushSnapshot();
    });

    mutation();
  }

  void captureImmediate(StateCapture mutation) {
    if (_isRestoring) {
      mutation();
      return;
    }

    _captureDebounce?.cancel();
    _pushSnapshot();
    mutation();
  }

  void _pushSnapshot() {
    onCapture?.call();
  }

  void pushSnapshot(NoteEditorSnapshot snapshot) {
    if (_isRestoring) return;

    _captureDebounce?.cancel();

    if (_undoStack.isNotEmpty) {
      final previous = _undoStack.last;
      if (_snapshotsEqual(previous, snapshot)) {
        return;
      }
    }

    _undoStack.add(snapshot);
    if (_undoStack.length > _maxSize) {
      _undoStack.removeAt(0);
    }

    _redoStack.clear();
    notifyListeners();
  }

  NoteEditorSnapshot? undo() {
    if (!canUndo) return null;

    _isRestoring = true;
    final current = _undoStack.removeLast();
    _redoStack.add(current);

    final previous = _undoStack.last;
    _isRestoring = false;

    notifyListeners();
    return previous;
  }

  NoteEditorSnapshot? redo() {
    if (!canRedo) return null;

    _isRestoring = true;
    final next = _redoStack.removeLast();
    _undoStack.add(next);
    _isRestoring = false;

    notifyListeners();
    return next;
  }

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
    notifyListeners();
  }

  bool _snapshotsEqual(NoteEditorSnapshot a, NoteEditorSnapshot b) {
    if (a.title != b.title) return false;
    if (a.activeBlockId != b.activeBlockId) return false;
    if (a.folder != b.folder) return false;
    if (a.isPinned != b.isPinned) return false;
    if (a.colorValue != b.colorValue) return false;
    if (a.imageBlobId != b.imageBlobId) return false;
    if (a.labels.length != b.labels.length) return false;
    for (int i = 0; i < a.labels.length; i++) {
      if (a.labels[i] != b.labels[i]) return false;
    }
    if (a.blocks.length != b.blocks.length) return false;
    for (int i = 0; i < a.blocks.length; i++) {
      if (!_blocksEqual(a.blocks[i], b.blocks[i])) return false;
    }
    return true;
  }

  bool _blocksEqual(NoteBlock a, NoteBlock b) {
    if (a.id != b.id) return false;
    if (a.type != b.type) return false;
    if (a.text != b.text) return false;
    if (a.checklist.length != b.checklist.length) return false;
    for (int i = 0; i < a.checklist.length; i++) {
      final ca = a.checklist[i];
      final cb = b.checklist[i];
      if (ca.id != cb.id ||
          ca.text != cb.text ||
          ca.isChecked != cb.isChecked) {
        return false;
      }
    }
    if (a.table?.headers.length != b.table?.headers.length) return false;
    if (a.table != null) {
      for (int i = 0; i < a.table!.headers.length; i++) {
        if (a.table!.headers[i] != b.table!.headers[i]) return false;
      }
      if (a.table!.rows.length != b.table!.rows.length) return false;
      for (int r = 0; r < a.table!.rows.length; r++) {
        if (a.table!.rows[r].length != b.table!.rows[r].length) return false;
        for (int c = 0; c < a.table!.rows[r].length; c++) {
          if (a.table!.rows[r][c] != b.table!.rows[r][c]) return false;
        }
      }
    }
    if (a.drawing?.strokes.length != b.drawing?.strokes.length) return false;
    if (a.drawing != null && b.drawing != null) {
      if (a.drawing!.id != b.drawing!.id) return false;
      for (int i = 0; i < a.drawing!.strokes.length; i++) {
        final sa = a.drawing!.strokes[i];
        final sb = b.drawing!.strokes[i];
        if (sa.colorValue != sb.colorValue ||
            sa.strokeWidth != sb.strokeWidth ||
            sa.tool != sb.tool ||
            sa.points.length != sb.points.length) {
          return false;
        }
        for (int p = 0; p < sa.points.length; p++) {
          if (sa.points[p] != sb.points[p]) return false;
        }
      }
    }
    if (a.attachment?.blobId != b.attachment?.blobId) return false;
    if (a.attachment?.name != b.attachment?.name) return false;
    if (a.attachment?.mimeType != b.attachment?.mimeType) return false;
    if (a.attachment?.type != b.attachment?.type) return false;
    if (a.linkPreviews.length != b.linkPreviews.length) return false;
    for (int i = 0; i < a.linkPreviews.length; i++) {
      if (a.linkPreviews[i].url != b.linkPreviews[i].url) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _captureDebounce?.cancel();
    _undoStack.clear();
    _redoStack.clear();
    super.dispose();
  }
}
