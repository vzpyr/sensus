import 'package:flutter/material.dart';

import '../models/note.dart';
import '../theme/sensus_tokens.dart';
import 'floating_toolbar.dart';

class FloatingNoteToolbar extends StatelessWidget {
  final bool isVisible;
  final int selectedCount;
  final int totalCount;
  final NoteFolder currentFolder;
  final bool isAllPinned;
  final bool isSomePinned;
  final VoidCallback onClearSelection;
  final VoidCallback onToggleSelectAll;
  final VoidCallback? onPinPressed;
  final VoidCallback onArchivePressed;
  final VoidCallback onTrashPressed;

  const FloatingNoteToolbar({
    super.key,
    required this.isVisible,
    required this.selectedCount,
    required this.totalCount,
    required this.currentFolder,
    this.isAllPinned = false,
    this.isSomePinned = false,
    required this.onClearSelection,
    required this.onToggleSelectAll,
    this.onPinPressed,
    required this.onArchivePressed,
    required this.onTrashPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isAllSelected = selectedCount > 0 && selectedCount >= totalCount;

    final IconData archiveIcon;
    final String archiveTooltip;
    switch (currentFolder) {
      case NoteFolder.notes:
        archiveIcon = Icons.archive_outlined;
        archiveTooltip = 'Archive';
        break;
      case NoteFolder.archive:
        archiveIcon = Icons.unarchive_outlined;
        archiveTooltip = 'Unarchive';
        break;
      case NoteFolder.trash:
        archiveIcon = Icons.restore_from_trash_rounded;
        archiveTooltip = 'Restore';
        break;
    }

    final IconData trashIcon;
    final String trashTooltip;
    switch (currentFolder) {
      case NoteFolder.trash:
        trashIcon = Icons.delete_forever_outlined;
        trashTooltip = 'Delete forever';
        break;
      case NoteFolder.notes:
      case NoteFolder.archive:
        trashIcon = Icons.delete_outline_rounded;
        trashTooltip = 'Move to trash';
        break;
    }

    final String pinTooltip = isAllPinned
        ? 'Pin none'
        : (isSomePinned ? 'Pin remaining' : 'Pin all');
    final IconData pinIcon = isAllPinned
        ? Icons.push_pin_rounded
        : Icons.push_pin_outlined;

    return FloatingToolbar(
      isVisible: isVisible,
      child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: isAllSelected
                          ? 'Select none'
                          : (selectedCount > 0
                                ? 'Select remaining'
                                : 'Select all'),
                      icon: AnimatedSwitcher(
                        duration: SensusMotion.standard,
                        switchInCurve: Curves.fastOutSlowIn,
                        switchOutCurve: Curves.fastOutSlowIn,
                        transitionBuilder: (child, animation) =>
                            FadeTransition(opacity: animation, child: child),
                        child: Icon(
                          isAllSelected
                              ? Icons.deselect_rounded
                              : Icons.select_all_rounded,
                          key: ValueKey(isAllSelected),
                        ),
                      ),
                      onPressed: onToggleSelectAll,
                    ),
                    if (currentFolder == NoteFolder.notes)
                      IconButton(
                        tooltip: pinTooltip,
                        icon: AnimatedSwitcher(
                          duration: SensusMotion.standard,
                          switchInCurve: Curves.fastOutSlowIn,
                          switchOutCurve: Curves.fastOutSlowIn,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(opacity: animation, child: child),
                          child: Icon(pinIcon, key: ValueKey(pinIcon)),
                        ),
                        onPressed: selectedCount > 0 ? onPinPressed : null,
                      ),
                    IconButton(
                      tooltip: archiveTooltip,
                      icon: AnimatedSwitcher(
                        duration: SensusMotion.standard,
                        switchInCurve: Curves.fastOutSlowIn,
                        switchOutCurve: Curves.fastOutSlowIn,
                        transitionBuilder: (child, animation) =>
                            FadeTransition(opacity: animation, child: child),
                        child: Icon(archiveIcon, key: ValueKey(archiveIcon)),
                      ),
                      onPressed: selectedCount > 0 ? onArchivePressed : null,
                    ),
                    IconButton(
                      tooltip: trashTooltip,
                      icon: AnimatedSwitcher(
                        duration: SensusMotion.standard,
                        switchInCurve: Curves.fastOutSlowIn,
                        switchOutCurve: Curves.fastOutSlowIn,
                        transitionBuilder: (child, animation) =>
                            FadeTransition(opacity: animation, child: child),
                        child: Icon(trashIcon, key: ValueKey(trashIcon)),
                      ),
                      onPressed: selectedCount > 0 ? onTrashPressed : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: SensusSpacing.xs),
                      child: AnimatedSwitcher(
                        duration: SensusMotion.fast,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: animation,
                            child: child,
                          ),
                        ),
                        child: Text(
                          '$selectedCount/$totalCount',
                          key: ValueKey(selectedCount),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: SensusIconSizes.compact,
                      ),
                      tooltip: 'Close',
                      onPressed: onClearSelection,
                    ),
                  ],
                ),
            );
  }
}
