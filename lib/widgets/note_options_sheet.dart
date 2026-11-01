import 'package:flutter/material.dart';

class NoteOptionsSheet extends StatelessWidget {
  final bool isPinned;
  final bool isArchived;
  final bool isTrash;
  final VoidCallback onTogglePin;
  final VoidCallback onClone;
  final VoidCallback onExport;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  const NoteOptionsSheet({
    super.key,
    required this.isPinned,
    required this.isArchived,
    required this.isTrash,
    required this.onTogglePin,
    required this.onClone,
    required this.onExport,
    required this.onArchive,
    required this.onDelete,
  });

  bool get _canPin => !isArchived && !isTrash;

  static Future<void> show({
    required BuildContext context,
    required bool isPinned,
    required bool isArchived,
    required bool isTrash,
    required VoidCallback onTogglePin,
    required VoidCallback onClone,
    required VoidCallback onExport,
    required VoidCallback onArchive,
    required VoidCallback onDelete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        void close(VoidCallback action) {
          Navigator.of(sheetContext).pop();
          action();
        }

        return NoteOptionsSheet(
          isPinned: isPinned,
          isArchived: isArchived,
          isTrash: isTrash,
          onTogglePin: () => close(onTogglePin),
          onClone: () => close(onClone),
          onExport: () => close(onExport),
          onArchive: () => close(onArchive),
          onDelete: () => close(onDelete),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_canPin)
            ListTile(
              leading: Icon(
                isPinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
              ),
              title: Text(isPinned ? 'Unpin' : 'Pin'),
              onTap: onTogglePin,
            ),
          ListTile(
            leading: const Icon(Icons.copy_rounded),
            title: const Text('Clone'),
            onTap: onClone,
          ),
          ListTile(
            leading: const Icon(Icons.download_rounded),
            title: const Text('Export'),
            onTap: onExport,
          ),
          ListTile(
            leading: Icon(
              isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
            ),
            title: Text(isArchived ? 'Unarchive' : 'Archive'),
            onTap: onArchive,
          ),
          ListTile(
            leading: Icon(
              isTrash
                  ? Icons.delete_forever_outlined
                  : Icons.delete_outline_rounded,
              color: theme.colorScheme.error,
            ),
            title: Text(
              isTrash ? 'Delete forever' : 'Move to trash',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}
