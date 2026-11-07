import 'package:flutter/material.dart';

import '../../models/note_sort_option.dart';
import '../../theme/sensus_tokens.dart';

class NoteSortBottomSheet extends StatelessWidget {
  final NoteSortOption selectedOption;
  final SortDirection currentDirection;
  final ValueChanged<NoteSortOption> onOptionSelected;
  final ValueChanged<SortDirection> onDirectionSelected;

  const NoteSortBottomSheet({
    super.key,
    required this.selectedOption,
    required this.currentDirection,
    required this.onOptionSelected,
    required this.onDirectionSelected,
  });

  static Future<void> show({
    required BuildContext context,
    required NoteSortOption currentOption,
    required SortDirection currentDirection,
    required ValueChanged<NoteSortOption> onOptionSelected,
    required ValueChanged<SortDirection> onDirectionSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => NoteSortBottomSheet(
        selectedOption: currentOption,
        currentDirection: currentDirection,
        onOptionSelected: onOptionSelected,
        onDirectionSelected: onDirectionSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: SensusSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SensusSpacing.xl,
                vertical: SensusSpacing.sm,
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
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SensusSpacing.xl,
                vertical: SensusSpacing.sm,
              ),
              child: Row(
                children: [
                  Text('Direction', style: theme.textTheme.titleMedium),
                  const Spacer(),
                  SegmentedButton<SortDirection>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<SortDirection>(
                        value: SortDirection.ascending,
                        label: Text('Ascending'),
                      ),
                      ButtonSegment<SortDirection>(
                        value: SortDirection.descending,
                        label: Text('Descending'),
                      ),
                    ],
                    selected: {currentDirection},
                    onSelectionChanged: (selected) {
                      onDirectionSelected(selected.first);
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
