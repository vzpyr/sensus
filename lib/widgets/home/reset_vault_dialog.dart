import 'package:flutter/material.dart';

abstract final class ResetVaultDialog {
  static Future<void> show({
    required BuildContext context,
    required VoidCallback onReset,
  }) {
    final theme = Theme.of(context);
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: theme.colorScheme.error,
          ),
          title: const Text('Reset vault?'),
          content: const Text(
            'This will permanently delete all encrypted notes and settings. This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onReset();
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }
}
