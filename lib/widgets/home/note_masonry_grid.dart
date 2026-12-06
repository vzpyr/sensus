import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/note.dart';
import '../../models/note_color_presets.dart';
import '../../navigation/dual_origin_page_route.dart';
import '../../navigation/note_card_registry.dart';
import '../../repositories/notes_repository.dart';
import '../../screens/note_editor_screen.dart';
import '../cards/note_card.dart';
import '../../theme/sensus_tokens.dart';

List<Note> orderedNotesForGrid(List<Note> notes) => [
  ...notes.where((note) => note.isPinned),
  ...notes.where((note) => !note.isPinned),
];

class NoteMasonryGrid extends StatelessWidget {
  final List<Note> notes;
  final NotesRepository repository;
  final EdgeInsetsGeometry padding;
  final Set<String> selectedNoteIds;
  final bool isSelectionMode;
  final ValueChanged<String>? onToggleSelect;
  final ValueChanged<String>? onLongPressSelect;
  final ValueChanged<String>? onShiftSelect;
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
    this.onShiftSelect,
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
    final isSelected = selectedNoteIds.contains(note.id);

    return ListenableBuilder(
      listenable: NoteCardRegistry.instance,
      builder: (context, _) {
        final isHidden = NoteCardRegistry.instance.isHidden(note.id);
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
                if (HardwareKeyboard.instance.isShiftPressed &&
                    onShiftSelect != null) {
                  onShiftSelect!(note.id);
                } else if (isSelectionMode) {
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
      },
    );
  }

  Widget _buildSequentialGrid(List<Note> sectionNotes) {
    if (sectionNotes.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        const maxCrossAxisExtent = 240.0;
        const spacing = SensusSpacing.md;
        final crossAxisExtent = constraints.crossAxisExtent;
        final columnCount = (crossAxisExtent / (maxCrossAxisExtent + spacing))
            .ceil()
            .clamp(1, 12);
        final columnWidth =
            (crossAxisExtent - spacing * (columnCount - 1)) / columnCount;

        final slivers = <Widget>[];
        for (int column = 0; column < columnCount; column++) {
          if (column > 0) {
            slivers.add(
              SliverConstrainedCrossAxis(
                maxExtent: spacing,
                sliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),
            );
          }

          final itemCount = sectionNotes.length <= column
              ? 0
              : ((sectionNotes.length - column - 1) ~/ columnCount) + 1;
          slivers.add(
            SliverConstrainedCrossAxis(
              maxExtent: columnWidth,
              sliver: SliverList.builder(
                itemCount: itemCount,
                itemBuilder: (context, index) {
                  final note = sectionNotes[column + index * columnCount];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index < itemCount - 1 ? spacing : 0,
                    ),
                    child: _buildCard(context, note),
                  );
                },
              ),
            ),
          );
        }

        return SliverCrossAxisGroup(slivers: slivers);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) {
      return const SizedBox.expand();
    }

    final theme = Theme.of(context);
    final orderedNotes = orderedNotesForGrid(notes);
    final pinnedNotes = orderedNotes.where((n) => n.isPinned).toList();
    final unpinnedNotes = orderedNotes.where((n) => !n.isPinned).toList();
    final hasPinned = pinnedNotes.isNotEmpty;
    final resolvedPadding = padding.resolve(Directionality.of(context));

    final slivers = <Widget>[];

    if (hasPinned) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: SensusSpacing.sm),
            child: Text(
              'Pinned',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
      slivers.add(_buildSequentialGrid(pinnedNotes));

      if (unpinnedNotes.isNotEmpty) {
        slivers.add(
          SliverToBoxAdapter(
            child: Padding(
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
          ),
        );
        slivers.add(_buildSequentialGrid(unpinnedNotes));
      }
    } else {
      slivers.add(_buildSequentialGrid(notes));
    }

    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverPadding(
          padding: resolvedPadding,
          sliver: SliverMainAxisGroup(slivers: slivers),
        ),
      ],
    );
  }
}
