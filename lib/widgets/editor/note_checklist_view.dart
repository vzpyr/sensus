import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../controllers/note_search_controller.dart';
import '../../models/note_checklist_item.dart';
import '../../theme/sensus_tokens.dart';
import '../../utils/search_highlight_helper.dart';

class NoteChecklistView extends StatefulWidget {
  final List<NoteChecklistItem> items;
  final ValueChanged<List<NoteChecklistItem>> onChanged;
  final VoidCallback? onDeleted;
  final NoteSearchController? searchController;
  final String? blockId;

  const NoteChecklistView({
    super.key,
    required this.items,
    required this.onChanged,
    this.onDeleted,
    this.searchController,
    this.blockId,
  });

  @override
  State<NoteChecklistView> createState() => _NoteChecklistViewState();
}

class _NoteChecklistViewState extends State<NoteChecklistView> {
  final Map<String, SearchHighlightEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant NoteChecklistView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
  }

  void _syncControllers() {
    final validIds = <String>{};
    for (final item in widget.items) {
      validIds.add(item.id);
      if (!_controllers.containsKey(item.id)) {
        _controllers[item.id] = SearchHighlightEditingController(
          text: item.text,
        );
      } else if (_controllers[item.id]!.text != item.text) {
        final controller = _controllers[item.id]!;
        if (!controller.value.isComposingRangeValid) {
          controller.text = item.text;
        }
      }
    }
    _controllers.removeWhere((id, controller) {
      if (!validIds.contains(id)) {
        controller.dispose();
        return true;
      }
      return false;
    });
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _toggleChecked(int index) {
    final item = widget.items[index];
    final currentText = _controllers[item.id]?.text ?? item.text;
    final updated = List<NoteChecklistItem>.from(widget.items);
    updated[index] = item.copyWith(
      text: currentText,
      isChecked: !item.isChecked,
    );
    widget.onChanged(updated);
  }

  void _updateText(int index, String newText) {
    final item = widget.items[index];
    final updated = List<NoteChecklistItem>.from(widget.items);
    updated[index] = item.copyWith(text: newText);
    widget.onChanged(updated);
  }

  void _removeItem(int index) {
    final updated = List<NoteChecklistItem>.from(widget.items)..removeAt(index);
    if (updated.isEmpty) {
      widget.onDeleted?.call();
    }
    widget.onChanged(updated);
  }

  void _addNewItem() {
    final updated = List<NoteChecklistItem>.from(widget.items)
      ..add(
        NoteChecklistItem(id: const Uuid().v4(), text: '', isChecked: false),
      );
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...widget.items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final controller = _controllers[item.id];
          if (controller != null) {
            controller.updateSearchHighlight(
              query: widget.searchController?.searchQuery ?? '',
              activeRange: widget.searchController?.activeMatchFor(
                widget.blockId ?? '',
                item.id,
              ),
              isTargetActive:
                  widget.searchController?.isTargetActive(
                    widget.blockId ?? '',
                    item.id,
                  ) ??
                  false,
            );
          }

          return Padding(
            key: ValueKey(item.id),
            padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Checkbox(
                  value: item.isChecked,
                  onChanged: (_) => _toggleChecked(index),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      decoration: item.isChecked
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: item.isChecked
                          ? theme.colorScheme.outline
                          : theme.colorScheme.onSurface,
                    ),
                    decoration: const InputDecoration.collapsed(
                      hintText: 'List item',
                    ),
                    onChanged: (val) => _updateText(index, val),
                    onSubmitted: (_) => _addNewItem(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Delete item',
                  color: theme.colorScheme.outline,
                  onPressed: () => _removeItem(index),
                ),
              ],
            ),
          );
        }),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _addNewItem,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add item'),
          ),
        ),
      ],
    );
  }
}
