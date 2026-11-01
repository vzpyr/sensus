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
  });

  void _openNote(BuildContext context, Note note) {
    final startRect = NoteCardRegistry.instance.getRect(note.id);
    if (startRect == null) return;

    final theme = Theme.of(context);
    final noteColor = NoteColorPresets.resolveColor(
      note.colorValue,
      theme.brightness,
    );
    final cardColor =
        noteColor ??
        (theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow);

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
        if (!hasPinned) {
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: resolvedPadding,
                sliver: SliverMasonryGrid.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: SensusSpacing.md,
                  crossAxisSpacing: SensusSpacing.md,
                  childCount: notes.length,
                  itemBuilder: (context, index) =>
                      _buildCard(context, notes[index]),
                ),
              ),
            ],
          );
        }

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                resolvedPadding.left,
                resolvedPadding.top,
                resolvedPadding.right,
                SensusSpacing.sm,
              ),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Pinned',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                resolvedPadding.left,
                0,
                resolvedPadding.right,
                unpinnedNotes.isEmpty ? resolvedPadding.bottom : 0,
              ),
              sliver: SliverMasonryGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: SensusSpacing.md,
                crossAxisSpacing: SensusSpacing.md,
                childCount: pinnedNotes.length,
                itemBuilder: (context, index) =>
                    _buildCard(context, pinnedNotes[index]),
              ),
            ),
            if (unpinnedNotes.isNotEmpty) ...[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  resolvedPadding.left,
                  SensusSpacing.lg,
                  resolvedPadding.right,
                  SensusSpacing.sm,
                ),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Unpinned',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  resolvedPadding.left,
                  0,
                  resolvedPadding.right,
                  resolvedPadding.bottom,
                ),
                sliver: SliverMasonryGrid.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: SensusSpacing.md,
                  crossAxisSpacing: SensusSpacing.md,
                  childCount: unpinnedNotes.length,
                  itemBuilder: (context, index) =>
                      _buildCard(context, unpinnedNotes[index]),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
