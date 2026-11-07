import 'package:flutter/material.dart';

import '../../repositories/encrypted_notes_repository.dart';
import '../../repositories/notes_repository.dart';
import '../../theme/sensus_tokens.dart';
import '../common/sync_indicator_button.dart';

class NoteEditorAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Color? backgroundColor;
  final bool isImportingMedia;
  final VoidCallback onBack;
  final NotesRepository repository;
  final Future<void> Function() onFlush;
  final VoidCallback onShowLabels;
  final VoidCallback onShowInfo;
  final VoidCallback onShowOptions;

  const NoteEditorAppBar({
    super.key,
    this.backgroundColor,
    required this.isImportingMedia,
    required this.onBack,
    required this.repository,
    required this.onFlush,
    required this.onShowLabels,
    required this.onShowInfo,
    required this.onShowOptions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      backgroundColor: backgroundColor ?? theme.colorScheme.surface,
      bottom: isImportingMedia
          ? const PreferredSize(
              preferredSize: Size.fromHeight(SensusSpacing.xs),
              child: LinearProgressIndicator(),
            )
          : null,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        tooltip: 'Back',
        onPressed: onBack,
      ),
      actions: [
        if (repository is EncryptedNotesRepository)
          SyncIndicatorButton(
            syncService: (repository as EncryptedNotesRepository).syncService,
            onPreSync: onFlush,
          ),
        IconButton(
          icon: const Icon(Icons.label_outline_rounded),
          tooltip: 'Edit labels',
          onPressed: onShowLabels,
        ),
        IconButton(
          icon: const Icon(Icons.info_outline_rounded),
          tooltip: 'Note details',
          onPressed: onShowInfo,
        ),
        IconButton(
          icon: const Icon(Icons.more_vert_rounded),
          tooltip: 'More options',
          onPressed: onShowOptions,
        ),
      ],
    );
  }
}
