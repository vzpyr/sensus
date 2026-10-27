import 'package:flutter/material.dart';

class NoteCardRegistry extends ChangeNotifier {
  static final NoteCardRegistry instance = NoteCardRegistry._();
  NoteCardRegistry._();

  final Map<String, GlobalKey> _keys = {};
  final Set<String> _hiddenNoteIds = {};

  GlobalKey getOrCreateKey(String noteId) {
    return _keys.putIfAbsent(noteId, () => GlobalKey());
  }

  Rect? getRect(String noteId) {
    final key = _keys[noteId];
    final context = key?.currentContext;
    if (context == null) return null;
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return null;
    final navigator =
        Navigator.maybeOf(context)?.context.findRenderObject() as RenderBox?;
    if (navigator != null && navigator.hasSize) {
      return MatrixUtils.transformRect(
        renderBox.getTransformTo(navigator),
        Offset.zero & renderBox.size,
      );
    }
    return renderBox.localToGlobal(Offset.zero) & renderBox.size;
  }

  bool isHidden(String noteId) => _hiddenNoteIds.contains(noteId);

  void hideNote(String noteId) {
    if (_hiddenNoteIds.add(noteId)) {
      notifyListeners();
    }
  }

  void showNote(String noteId) {
    if (_hiddenNoteIds.remove(noteId)) {
      notifyListeners();
    }
  }

  void showAll() {
    if (_hiddenNoteIds.isNotEmpty) {
      _hiddenNoteIds.clear();
      notifyListeners();
    }
  }
}
