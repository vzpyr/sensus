import 'package:flutter/material.dart';

import '../theme/sensus_tokens.dart';

class NoteLabelsSheet extends StatefulWidget {
  final List<String> labels;
  final List<String> suggestions;
  final ValueChanged<List<String>> onChanged;

  const NoteLabelsSheet({
    super.key,
    required this.labels,
    required this.suggestions,
    required this.onChanged,
  });

  static Future<void> show({
    required BuildContext context,
    required List<String> labels,
    required List<String> suggestions,
    required ValueChanged<List<String>> onChanged,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => NoteLabelsSheet(
        labels: labels,
        suggestions: suggestions,
        onChanged: onChanged,
      ),
    );
  }

  @override
  State<NoteLabelsSheet> createState() => _NoteLabelsSheetState();
}

class _NoteLabelsSheetState extends State<NoteLabelsSheet> {
  late final List<String> _labels = List<String>.from(widget.labels);
  late final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _add([String? explicit]) {
    final text = (explicit ?? _textController.text).trim();
    if (text.isEmpty || _labels.contains(text)) return;
    setState(() {
      _labels.add(text);
    });
    _textController.clear();
    widget.onChanged(List<String>.from(_labels));
  }

  void _remove(String label) {
    setState(() {
      _labels.remove(label);
    });
    widget.onChanged(List<String>.from(_labels));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          SensusSpacing.xxl,
          SensusSpacing.none,
          SensusSpacing.xxl,
          MediaQuery.viewInsetsOf(context).bottom + SensusSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Labels',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: SensusSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: 'Enter label...',
                      isDense: true,
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest,
                      border: const OutlineInputBorder(
                        borderRadius: SensusShapes.pillRadius,
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: const OutlineInputBorder(
                        borderRadius: SensusShapes.pillRadius,
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: SensusShapes.pillRadius,
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: SensusSpacing.lg,
                        vertical: SensusSpacing.sm,
                      ),
                    ),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                const SizedBox(width: SensusSpacing.sm),
                IconButton.filledTonal(
                  icon: const Icon(Icons.add_rounded),
                  tooltip: 'Add label',
                  onPressed: _add,
                ),
              ],
            ),
            if (_labels.isNotEmpty) ...[
              const SizedBox(height: SensusSpacing.lg),
              Wrap(
                spacing: SensusSpacing.sm,
                runSpacing: SensusSpacing.sm,
                children: _labels
                    .map(
                      (label) => InputChip(
                        label: Text(label),
                        onDeleted: () => _remove(label),
                        deleteIcon: const Icon(
                          Icons.close_rounded,
                          size: SensusIconSizes.compact,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (widget.suggestions.isNotEmpty) ...[
              const SizedBox(height: SensusSpacing.lg),
              Text(
                'Suggestions',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
              const SizedBox(height: SensusSpacing.sm),
              Wrap(
                spacing: SensusSpacing.sm,
                runSpacing: SensusSpacing.sm,
                children: widget.suggestions
                    .map(
                      (label) => ActionChip(
                        avatar: const Icon(
                          Icons.add_rounded,
                          size: SensusIconSizes.compact,
                        ),
                        label: Text(label),
                        onPressed: () => _add(label),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
