import 'package:flutter/material.dart';

import '../models/note.dart';
import '../theme/sensus_tokens.dart';

class EmptyNotesView extends StatelessWidget {
  final NoteFolder folder;
  final bool isSearching;

  const EmptyNotesView({
    super.key,
    required this.folder,
    this.isSearching = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final IconData icon;
    final String message;

    if (isSearching) {
      icon = Icons.search_off_rounded;
      message = 'No matching notes';
    } else {
      switch (folder) {
        case NoteFolder.notes:
          icon = Icons.notes_rounded;
          message = 'Your notes appear here';
          break;
        case NoteFolder.archive:
          icon = Icons.archive_outlined;
          message = 'Archived notes appear here';
          break;
        case NoteFolder.trash:
          icon = Icons.delete_outline_rounded;
          message = 'Trashed notes appear here';
          break;
      }
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SensusSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: SensusIconSizes.emptyState,
              color: theme.colorScheme.outline.withValues(alpha: SensusOpacity.high),
            ),
            const SizedBox(height: SensusSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
