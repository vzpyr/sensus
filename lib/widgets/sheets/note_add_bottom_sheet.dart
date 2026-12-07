import 'package:flutter/material.dart';

import '../../theme/sensus_tokens.dart';

enum NoteAddOption {
  audio(label: 'Audio', icon: Icons.mic_none_outlined),
  checklist(label: 'Checklist', icon: Icons.check_box_outlined),
  code(label: 'Code block', icon: Icons.code_rounded),
  drawing(label: 'Drawing', icon: Icons.brush_outlined),
  media(label: 'Media', icon: Icons.perm_media_outlined),
  table(label: 'Table', icon: Icons.table_chart_outlined);

  final String label;
  final IconData icon;

  const NoteAddOption({required this.label, required this.icon});
}

class NoteAddBottomSheet extends StatelessWidget {
  final ValueChanged<NoteAddOption> onOptionSelected;

  const NoteAddBottomSheet({super.key, required this.onOptionSelected});

  static Future<void> show({
    required BuildContext context,
    required ValueChanged<NoteAddOption> onOptionSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => NoteAddBottomSheet(onOptionSelected: onOptionSelected),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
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
                child: Text('Add to note', style: theme.textTheme.titleMedium),
              ),
              for (final option in NoteAddOption.values)
                ListTile(
                  leading: Icon(option.icon),
                  title: Text(option.label),
                  onTap: () {
                    Navigator.of(context).pop();
                    onOptionSelected(option);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
