import 'package:flutter/material.dart';

import '../models/note_sort_option.dart';

class NoteSortBottomSheet extends StatelessWidget {
  final NoteSortOption selectedOption;
  final ValueChanged<NoteSortOption> onOptionSelected;

  const NoteSortBottomSheet({
    super.key,
    required this.selectedOption,
    required this.onOptionSelected,
  });

  static Future<void> show({
    required BuildContext context,
    required NoteSortOption currentOption,
    required ValueChanged<NoteSortOption> onOptionSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => NoteSortBottomSheet(
        selectedOption: currentOption,
        onOptionSelected: onOptionSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 8.0,
              ),
              child: Text('Sort by', style: theme.textTheme.titleMedium),
            ),
            RadioGroup<NoteSortOption>(
              groupValue: selectedOption,
              onChanged: (val) {
                if (val != null) {
                  onOptionSelected(val);
                  Navigator.of(context).pop();
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: NoteSortOption.values
                    .map(
                      (option) => RadioListTile<NoteSortOption>(
                        value: option,
                        title: Text(option.label),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
