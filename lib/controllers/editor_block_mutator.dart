import 'package:uuid/uuid.dart';

import '../models/models.dart';
import 'rich_markdown_editing_controller.dart';

abstract final class EditorBlockMutator {
  static (List<NoteBlock>, String) insertBlock({
    required List<NoteBlock> blocks,
    required NoteBlock newBlock,
    String? anchorId,
    required String? activeBlockId,
    required RichMarkdownEditingController? Function(String id)
    getTextController,
    required void Function(String id) onDisposeController,
  }) {
    final list = List<NoteBlock>.from(blocks);
    int targetIndex = list.indexWhere(
      (b) => b.id == (anchorId ?? activeBlockId),
    );
    if (targetIndex < 0) {
      targetIndex = list.isEmpty ? 0 : list.length - 1;
    }

    if (list.isNotEmpty &&
        targetIndex < list.length &&
        list[targetIndex].type == NoteBlockType.text) {
      final currentBlock = list[targetIndex];
      final ctrl = getTextController(currentBlock.id);
      final text = ctrl?.text ?? currentBlock.text;

      if (text.trim().isEmpty) {
        onDisposeController(currentBlock.id);
        list[targetIndex] = newBlock;
      } else {
        final sel = ctrl?.selection;
        final cursorPos = (sel != null && sel.isValid && sel.isCollapsed)
            ? sel.baseOffset
            : text.length;
        final clamped = cursorPos.clamp(0, text.length);
        final before = text.substring(0, clamped);
        final after = text.substring(clamped);

        if (before.isEmpty) {
          list[targetIndex] = currentBlock.copyWith(text: after);
          ctrl?.text = after;
          list.insert(targetIndex, newBlock);
        } else if (after.isEmpty) {
          list[targetIndex] = currentBlock.copyWith(text: before);
          ctrl?.text = before;
          list.insert(targetIndex + 1, newBlock);
        } else {
          list[targetIndex] = currentBlock.copyWith(text: before);
          ctrl?.text = before;
          final afterBlock = NoteBlock(
            id: const Uuid().v4(),
            type: NoteBlockType.text,
            text: after,
          );
          list.insert(targetIndex + 1, newBlock);
          list.insert(targetIndex + 2, afterBlock);
        }
      }
    } else {
      final insertAt = targetIndex >= 0 ? targetIndex + 1 : list.length;
      list.insert(insertAt, newBlock);
    }

    return (list, newBlock.id);
  }

  static (List<NoteBlock>, String?, NoteBlock?) removeBlockAt({
    required List<NoteBlock> blocks,
    required int index,
    required void Function(String id) onDisposeController,
    required void Function(String id, String text) onUpdateControllerText,
  }) {
    if (index < 0 || index >= blocks.length) {
      return (blocks, null, null);
    }
    final list = List<NoteBlock>.from(blocks);
    final removed = list.removeAt(index);
    onDisposeController(removed.id);

    if (list.isEmpty) {
      final textBlock = NoteBlock(
        id: const Uuid().v4(),
        type: NoteBlockType.text,
        text: '',
      );
      list.add(textBlock);
      return (list, textBlock.id, textBlock);
    }

    for (int i = list.length - 1; i > 0; i--) {
      if (list[i].type == NoteBlockType.text &&
          list[i - 1].type == NoteBlockType.text &&
          (list[i - 1].linkPreview == null ||
              list[i - 1].linkPreview!.isDismissed)) {
        final prev = list[i - 1];
        final curr = list[i];
        final mergedText = prev.text.isEmpty
            ? curr.text
            : (curr.text.isEmpty ? prev.text : '${prev.text}\n${curr.text}');
        list[i - 1] = prev.copyWith(text: mergedText);
        final oldCurr = list.removeAt(i);
        onDisposeController(oldCurr.id);
        onUpdateControllerText(prev.id, mergedText);
      }
    }

    final targetIndex = (index - 1).clamp(0, list.length - 1);
    final targetBlock = list[targetIndex];
    return (list, targetBlock.id, targetBlock);
  }

  static (List<NoteBlock>, bool) mergeAdjacentTextBlocks({
    required List<NoteBlock> blocks,
    required void Function(String id) onDisposeController,
    required void Function(String id, String text) onUpdateControllerText,
  }) {
    final list = List<NoteBlock>.from(blocks);
    bool changed = false;
    for (int i = list.length - 1; i > 0; i--) {
      if (list[i].type == NoteBlockType.text &&
          list[i - 1].type == NoteBlockType.text &&
          (list[i - 1].linkPreview == null ||
              list[i - 1].linkPreview!.isDismissed)) {
        final prev = list[i - 1];
        final curr = list[i];
        final mergedText = prev.text.isEmpty
            ? curr.text
            : (curr.text.isEmpty ? prev.text : '${prev.text}\n${curr.text}');
        list[i - 1] = prev.copyWith(text: mergedText);
        final removed = list.removeAt(i);
        onDisposeController(removed.id);
        onUpdateControllerText(prev.id, mergedText);
        changed = true;
      }
    }
    return (list, changed);
  }

  static (List<NoteBlock>, NoteBlock, bool) insertTextBlockAfter({
    required List<NoteBlock> blocks,
    required int index,
  }) {
    final list = List<NoteBlock>.from(blocks);
    if (index < list.length - 1 && list[index + 1].type == NoteBlockType.text) {
      return (list, list[index + 1], true);
    }
    final newBlock = NoteBlock(
      id: const Uuid().v4(),
      type: NoteBlockType.text,
      text: '',
    );
    list.insert(index + 1, newBlock);
    return (list, newBlock, false);
  }
}
