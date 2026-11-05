import 'package:flutter/material.dart';

import '../controllers/note_editor_history.dart';
import 'floating_pill.dart';

final FocusNode _nonFocusable = FocusNode(
  canRequestFocus: false,
  skipTraversal: true,
);

class EditorUndoRedoBar extends StatelessWidget {
  final NoteEditorHistory history;
  final FocusNode contentFocusNode;
  final VoidCallback onUndo;
  final VoidCallback onRedo;

  const EditorUndoRedoBar({
    super.key,
    required this.history,
    required this.contentFocusNode,
    required this.onUndo,
    required this.onRedo,
  });

  void _runAction(VoidCallback action) {
    action();
    if (!contentFocusNode.hasFocus) {
      contentFocusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: history,
      builder: (context, _) {
        return FloatingPill(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  focusNode: _nonFocusable,
                  icon: const Icon(Icons.undo_rounded),
                  tooltip: 'Undo',
                  onPressed: history.canUndo
                      ? () => _runAction(onUndo)
                      : null,
                ),
                IconButton(
                  focusNode: _nonFocusable,
                  icon: const Icon(Icons.redo_rounded),
                  tooltip: 'Redo',
                  onPressed: history.canRedo
                      ? () => _runAction(onRedo)
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}