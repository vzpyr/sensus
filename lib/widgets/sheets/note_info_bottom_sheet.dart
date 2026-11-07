import 'package:flutter/material.dart';

import '../../theme/sensus_tokens.dart';

class NoteInfoBottomSheet extends StatelessWidget {
  final DateTime createdAt;
  final DateTime updatedAt;

  const NoteInfoBottomSheet({
    super.key,
    required this.createdAt,
    required this.updatedAt,
  });

  static Future<void> show({
    required BuildContext context,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) =>
          NoteInfoBottomSheet(createdAt: createdAt, updatedAt: updatedAt),
    );
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[local.month - 1];
    final day = local.day;
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$month $day, $year, $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SensusSpacing.xl,
          SensusSpacing.xs,
          SensusSpacing.xl,
          SensusSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline_rounded),
                const SizedBox(width: SensusSpacing.md),
                Text('Note details', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: SensusSpacing.lg),
            Text('Created', style: theme.textTheme.labelMedium),
            const SizedBox(height: SensusSpacing.xs),
            Text(_formatDateTime(createdAt), style: theme.textTheme.bodyMedium),
            const SizedBox(height: SensusSpacing.lg),
            Text('Updated', style: theme.textTheme.labelMedium),
            const SizedBox(height: SensusSpacing.xs),
            Text(_formatDateTime(updatedAt), style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
