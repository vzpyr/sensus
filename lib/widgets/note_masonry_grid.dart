import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../models/note.dart';
import '../models/note_color_presets.dart';
import '../navigation/dual_origin_page_route.dart';
import '../navigation/note_card_registry.dart';
import '../repositories/notes_repository.dart';
import '../screens/note_editor_screen.dart';
import 'note_card.dart';
import '../theme/sensus_tokens.dart';

class NoteMasonryGrid extends StatelessWidget {
  final List<Note> notes;
  final NotesRepository repository;
  final EdgeInsetsGeometry padding;
  final Set<String> selectedNoteIds;
  final bool isSelectionMode;
  final ValueChanged<String>? onToggleSelect;
  final ValueChanged<String>? onLongPressSelect;
  final ScrollController? controller;

  const NoteMasonryGrid({
    super.key,
    required this.notes,
    required this.repository,
    this.padding = const EdgeInsets.symmetric(
      horizontal: SensusSpacing.lg,
      vertical: SensusSpacing.sm,
    ),
    this.selectedNoteIds = const {},
    this.isSelectionMode = false,
    this.onToggleSelect,
    this.onLongPressSelect,
    this.controller,
  });

  void _openNote(BuildContext context, Note note) {
    final startRect = NoteCardRegistry.instance.getRect(note.id);
    if (startRect == null) return;

    final theme = Theme.of(context);
    final noteColor = NoteColorPresets.resolveColor(
      note.colorValue,
      theme.brightness,
    );
    final cardColor = noteColor ?? theme.colorScheme.surfaceContainerLow;

    NoteCardRegistry.instance.hideNote(note.id);

    Navigator.of(context)
        .push(
          DualOriginPageRoute(
            startRect: startRect,
            startColor: cardColor,
            startShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SensusSpacing.md),
            ),
            startClosedChild: NoteCard(note: note),
            builder: (context) =>
                NoteEditorScreen(initialNote: note, repository: repository),
          ),
        )
        .then((_) {
          NoteCardRegistry.instance.showNote(note.id);
        });
  }

  Widget _buildCard(BuildContext context, Note note) {
    final isHidden = NoteCardRegistry.instance.isHidden(note.id);
    final isSelected = selectedNoteIds.contains(note.id);

    return KeyedSubtree(
      key: NoteCardRegistry.instance.getOrCreateKey(note.id),
      child: Visibility(
        visible: !isHidden,
        maintainSize: true,
        maintainState: true,
        maintainAnimation: true,
        child: NoteCard(
          note: note,
          isSelected: isSelected,
          isSelectionMode: isSelectionMode,
          onTap: () {
            if (isSelectionMode) {
              onToggleSelect?.call(note.id);
            } else {
              _openNote(context, note);
            }
          },
          onLongPress: () {
            onLongPressSelect?.call(note.id);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) {
      return const SizedBox.expand();
    }

    final theme = Theme.of(context);
    final pinnedNotes = notes.where((n) => n.isPinned).toList();
    final unpinnedNotes = notes.where((n) => !n.isPinned).toList();
    final hasPinned = pinnedNotes.isNotEmpty;
    final resolvedPadding = padding.resolve(Directionality.of(context));

    return ListenableBuilder(
      listenable: NoteCardRegistry.instance,
      builder: (context, _) {
        final children = <Widget>[];

        if (hasPinned) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: SensusSpacing.sm),
              child: Text(
                'Pinned',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
          children.add(
            StaggeredGrid.extent(
              maxCrossAxisExtent: 240,
              mainAxisSpacing: SensusSpacing.md,
              crossAxisSpacing: SensusSpacing.md,
              children: [
                for (final note in pinnedNotes) _buildCard(context, note),
              ],
            ),
          );

          if (unpinnedNotes.isNotEmpty) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(
                  top: SensusSpacing.lg,
                  bottom: SensusSpacing.sm,
                ),
                child: Text(
                  'Unpinned',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
            children.add(
              StaggeredGrid.extent(
                maxCrossAxisExtent: 240,
                mainAxisSpacing: SensusSpacing.md,
                crossAxisSpacing: SensusSpacing.md,
                children: [
                  for (final note in unpinnedNotes) _buildCard(context, note),
                ],
              ),
            );
          }
        } else {
          children.add(
            StaggeredGrid.extent(
              maxCrossAxisExtent: 240,
              mainAxisSpacing: SensusSpacing.md,
              crossAxisSpacing: SensusSpacing.md,
              children: [for (final note in notes) _buildCard(context, note)],
            ),
          );
        }

        return SingleChildScrollView(
          controller: controller,
          padding: resolvedPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        );
      },
    );
  }
}
