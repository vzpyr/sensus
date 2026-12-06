import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../repositories/encrypted_notes_repository.dart';
import '../repositories/notes_repository.dart';
import '../services/link_preview_service.dart';
import '../services/trash_auto_delete_service.dart';
import '../theme/sensus_tokens.dart';
import '../utils/note_transfer_actions.dart';
import '../widgets/widgets.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final NotesRepository repository;
  final VoidCallback? onLockVault;
  final VoidCallback? onResetVault;

  const HomeScreen({
    super.key,
    required this.repository,
    this.onLockVault,
    this.onResetVault,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<ExpandableFabState> _fabKey = GlobalKey<ExpandableFabState>();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  late final AnimationController _searchAnimationController;
  late final Animation<double> _searchFadeAnimation;
  late final AppLifecycleListener _lifecycleListener;
  Timer? _trashRefreshTimer;
  Timer? _searchDebounceTimer;

  final Set<String> _selectedNoteIds = {};
  final Set<String> _selectedLabels = {};
  String? _selectionAnchorId;
  Set<String> _selectionBeforeAnchor = {};
  bool _filterUnlabeled = false;
  bool _isSelectionMode = false;
  NoteFolder _currentFolder = NoteFolder.notes;
  bool _isSearchActive = false;
  bool _isFabExpanded = false;
  String _searchQuery = '';
  NoteSortOption _sortOption = NoteSortOption.lastUpdated;
  SortDirection _sortDirection = SortDirection.descending;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        unawaited(TrashAutoDeleteService.run(widget.repository));
        if (widget.repository is EncryptedNotesRepository) {
          (widget.repository as EncryptedNotesRepository).syncService
              ?.syncNow();
        }
      },
    );
    _searchAnimationController = AnimationController(
      vsync: this,
      duration: Durations.medium1,
    );
    _searchFadeAnimation = CurvedAnimation(
      parent: _searchAnimationController,
      curve: Easing.standard,
    );
  }

  @override
  void dispose() {
    _trashRefreshTimer?.cancel();
    _searchDebounceTimer?.cancel();
    _lifecycleListener.dispose();
    _searchAnimationController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _openSearchOverlay() {
    if (_isFabExpanded) {
      _fabKey.currentState?.close();
    }
    if (_isSelectionMode) {
      _exitSelectionMode();
    }
    setState(() {
      _isSearchActive = true;
    });
    _searchAnimationController.forward();
    _searchFocusNode.requestFocus();
  }

  void _closeSearchOverlay() {
    _searchDebounceTimer?.cancel();
    _searchFocusNode.unfocus();
    setState(() {
      _isSearchActive = false;
    });
    _searchAnimationController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _searchQuery = '';
          _searchController.clear();
        });
      }
    });
  }

  void _selectFolder(NoteFolder folder) {
    if (_currentFolder == folder) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _exitSelectionMode();
    if (_isSearchActive) {
      _closeSearchOverlay();
    }
    setState(() {
      _currentFolder = folder;
    });
    _syncTrashRefreshTimer();
    if (folder == NoteFolder.trash) {
      unawaited(_runTrashAutoDelete());
    }
  }

  void _syncTrashRefreshTimer() {
    _trashRefreshTimer?.cancel();
    _trashRefreshTimer = null;
    if (_currentFolder != NoteFolder.trash) return;
    _trashRefreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      unawaited(_runTrashAutoDelete());
    });
  }

  Future<void> _runTrashAutoDelete() async {
    await TrashAutoDeleteService.run(widget.repository);
  }

  void _toggleLabelFilter(String label) {
    setState(() {
      if (_selectedLabels.contains(label)) {
        _selectedLabels.remove(label);
      } else {
        _selectedLabels.add(label);
      }
    });
  }

  void _clearLabelFilter() {
    setState(() {
      _selectedLabels.clear();
      _filterUnlabeled = false;
    });
  }

  void _toggleUnlabeledFilter() {
    setState(() {
      _filterUnlabeled = !_filterUnlabeled;
    });
  }

  void _onNoteLongPress(String id) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    HapticFeedback.selectionClick();
    setState(() {
      _isSelectionMode = true;
      if (_selectedNoteIds.remove(id)) {
        if (_selectionAnchorId == id) {
          _selectionAnchorId = null;
          _selectionBeforeAnchor = Set.of(_selectedNoteIds);
        }
        return;
      }
      _selectedNoteIds.add(id);
      _selectionAnchorId = id;
      _selectionBeforeAnchor = Set.of(_selectedNoteIds);
    });
  }

  void _onNoteToggle(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedNoteIds.remove(id)) {
        if (_selectionAnchorId == id) {
          _selectionAnchorId = null;
          _selectionBeforeAnchor = Set.of(_selectedNoteIds);
        }
        return;
      }
      _selectedNoteIds.add(id);
      _selectionAnchorId = id;
      _selectionBeforeAnchor = Set.of(_selectedNoteIds);
    });
  }

  void _onNoteShiftSelect(String id, List<Note> notes) {
    final ordered = orderedNotesForGrid(notes);
    final targetIndex = ordered.indexWhere((note) => note.id == id);
    if (targetIndex < 0) return;
    final anchorIndex = _selectionAnchorId == null
        ? -1
        : ordered.indexWhere((note) => note.id == _selectionAnchorId);
    HapticFeedback.selectionClick();
    setState(() {
      _isSelectionMode = true;
      if (anchorIndex < 0) {
        _selectedNoteIds.add(id);
        _selectionAnchorId = id;
        _selectionBeforeAnchor = Set.of(_selectedNoteIds);
        return;
      }
      final start = targetIndex < anchorIndex ? targetIndex : anchorIndex;
      final end = targetIndex < anchorIndex ? anchorIndex : targetIndex;
      _selectedNoteIds
        ..clear()
        ..addAll(_selectionBeforeAnchor);
      for (var index = start; index <= end; index++) {
        _selectedNoteIds.add(ordered[index].id);
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedNoteIds.clear();
      _selectionAnchorId = null;
      _selectionBeforeAnchor = {};
    });
  }

  void _toggleSelectAll(List<Note> notes) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedNoteIds.length >= notes.length) {
        _selectedNoteIds.clear();
      } else {
        _selectedNoteIds.addAll(notes.map((e) => e.id));
      }
      _selectionAnchorId = null;
      _selectionBeforeAnchor = Set.of(_selectedNoteIds);
    });
  }

  void _handlePinPressed() {
    final targetIds = _selectedNoteIds.toList();
    if (targetIds.isEmpty) return;

    final notes = widget.repository.getNotesByFolder(_currentFolder);
    final selectedNotes = notes.where((n) => targetIds.contains(n.id)).toList();
    final allPinned =
        selectedNotes.isNotEmpty && selectedNotes.every((n) => n.isPinned);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    widget.repository.updateNotesPinned(targetIds, !allPinned);
    _exitSelectionMode();

    final singular = allPinned ? 'Note unpinned' : 'Note pinned';
    final plural = allPinned ? 'notes unpinned' : 'notes pinned';
    messenger.showSnackBar(
      SensusSnackBar(
        content: Text(
          targetIds.length == 1 ? singular : '${targetIds.length} $plural',
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            widget.repository.updateNotesPinned(targetIds, allPinned);
          },
        ),
      ),
    );
  }

  void _handleArchivePressed() {
    final targetIds = _selectedNoteIds.toList();
    if (targetIds.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    final from = _currentFolder;
    final singular = switch (from) {
      NoteFolder.archive => 'Note unarchived',
      NoteFolder.trash => 'Note restored',
      NoteFolder.notes => 'Note archived',
    };
    final plural = switch (from) {
      NoteFolder.archive => 'notes unarchived',
      NoteFolder.trash => 'notes restored',
      NoteFolder.notes => 'notes archived',
    };
    final destination = switch (from) {
      NoteFolder.archive => NoteFolder.notes,
      NoteFolder.trash => NoteFolder.notes,
      NoteFolder.notes => NoteFolder.archive,
    };

    widget.repository.updateNotesFolder(targetIds, destination);
    _exitSelectionMode();
    messenger.showSnackBar(
      SensusSnackBar(
        persist: false,
        content: Text(
          targetIds.length == 1 ? singular : '${targetIds.length} $plural',
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            widget.repository.updateNotesFolder(targetIds, from);
          },
        ),
      ),
    );
  }

  void _handleTrashPressed() {
    final targetIds = _selectedNoteIds.toList();
    if (targetIds.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    if (_currentFolder == NoteFolder.trash) {
      widget.repository.deleteNotes(targetIds);
      _exitSelectionMode();
      messenger.showSnackBar(
        SensusSnackBar(
          content: Text(
            targetIds.length == 1
                ? 'Note deleted forever'
                : '${targetIds.length} notes deleted forever',
          ),
        ),
      );
    } else {
      final previousFolder = _currentFolder;
      widget.repository.updateNotesFolder(targetIds, NoteFolder.trash);
      _exitSelectionMode();
      unawaited(_runTrashAutoDelete());
      messenger.showSnackBar(
        SensusSnackBar(
          persist: false,
          content: Text(
            targetIds.length == 1
                ? 'Moved to trash'
                : '${targetIds.length} notes moved to trash',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              widget.repository.updateNotesFolder(targetIds, previousFolder);
            },
          ),
        ),
      );
    }
  }

  List<Note> _filterNotes(List<Note> notes) {
    if (_searchQuery.isEmpty) return notes;
    final query = _searchQuery.toLowerCase();
    return notes.where((note) => note.searchableText.contains(query)).toList();
  }

  String get _searchHint {
    switch (_currentFolder) {
      case NoteFolder.notes:
        return 'Search your notes';
      case NoteFolder.archive:
        return 'Search archive';
      case NoteFolder.trash:
        return 'Search trash';
    }
  }

  Widget _buildNotesView({
    required List<Note> notes,
    required bool isSearching,
    required ThemeData theme,
  }) {
    if (notes.isEmpty) {
      return EmptyNotesView(folder: _currentFolder, isSearching: isSearching);
    }

    return NoteMasonryGrid(
      notes: notes,
      repository: widget.repository,
      selectedNoteIds: _selectedNoteIds,
      isSelectionMode: _isSelectionMode,
      onToggleSelect: _onNoteToggle,
      onLongPressSelect: _onNoteLongPress,
      onShiftSelect: (id) => _onNoteShiftSelect(id, notes),
      padding: EdgeInsets.fromLTRB(
        SensusSpacing.lg,
        SensusSpacing.sm,
        SensusSpacing.lg,
        MediaQuery.paddingOf(context).bottom + SensusSpacing.xxl,
      ),
    );
  }

  void _showResetConfirmationDialog() {
    if (widget.onResetVault == null) return;
    ResetVaultDialog.show(context: context, onReset: widget.onResetVault!);
  }

  Future<void> _exportAllNotes() => NoteTransferActions.exportAllNotes(
    context: context,
    notes: widget.repository.getAllNotes(),
  );

  Future<void> _importMarkdownFiles() =>
      NoteTransferActions.importMarkdownFiles(
        context: context,
        repository: widget.repository,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final overlayStyle = isDark
        ? SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
          )
        : (_isFabExpanded
              ? SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarDividerColor: Colors.transparent,
                )
              : SystemUiOverlayStyle.dark.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarDividerColor: Colors.transparent,
                ));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          widget.repository,
          LinkPreviewService.previewsEnabled,
        ]),
        builder: (context, _) {
          final allNotes = widget.repository.getAllNotes();
          final allLabels = allNotes.expand((n) => n.labels).toSet().toList()
            ..sort();
          final rawFolderNotes = widget.repository.getNotesByFolder(
            _currentFolder,
          );
          final labelFilterCoversAll =
              _filterUnlabeled && _selectedLabels.length == allLabels.length;
          final baseNotes =
              labelFilterCoversAll ||
                  (_selectedLabels.isEmpty && !_filterUnlabeled)
              ? rawFolderNotes
              : rawFolderNotes
                    .where(
                      (n) =>
                          (_filterUnlabeled && n.labels.isEmpty) ||
                          n.labels.any(_selectedLabels.contains),
                    )
                    .toList();
          final folderNotes = _sortOption.sort(
            baseNotes,
            direction: _sortDirection,
          );
          final filteredNotes = _searchQuery.isEmpty
              ? folderNotes
              : _sortOption.sort(
                  _filterNotes(baseNotes),
                  direction: _sortDirection,
                );
          final activeNotes = _isSearchActive ? filteredNotes : folderNotes;
          final selectedNotes = activeNotes
              .where((n) => _selectedNoteIds.contains(n.id))
              .toList();
          final pinnedSelectedCount = selectedNotes
              .where((n) => n.isPinned)
              .length;
          final isAllPinned =
              selectedNotes.isNotEmpty &&
              pinnedSelectedCount == selectedNotes.length;
          final isSomePinned = pinnedSelectedCount > 0 && !isAllPinned;

          return PopScope(
            canPop: !_isSearchActive && !_isFabExpanded && !_isSelectionMode,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (_isSelectionMode) {
                _exitSelectionMode();
                return;
              }
              if (_isFabExpanded) {
                _fabKey.currentState?.close();
                return;
              }
              if (_isSearchActive) {
                _closeSearchOverlay();
              }
            },
            child: Scaffold(
              key: _scaffoldKey,
              drawer: AppDrawer(
                selectedFolder: _currentFolder,
                allLabels: allLabels,
                selectedLabels: _selectedLabels,
                selectedUnlabeled: _filterUnlabeled,
                onToggleLabel: _toggleLabelFilter,
                onToggleUnlabeled: _toggleUnlabeledFilter,
                onClearLabelFilter: _clearLabelFilter,
                onFolderSelected: (folder) {
                  _selectFolder(folder);
                  Navigator.of(context).pop();
                },
                onImport: () {
                  Navigator.of(context).pop();
                  _importMarkdownFiles();
                },
                onExport: () {
                  Navigator.of(context).pop();
                  _exportAllNotes();
                },
                onSettings: () {
                  Navigator.of(context).pop();
                  Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) =>
                              SettingsScreen(repository: widget.repository),
                        ),
                      )
                      .then((_) {
                        unawaited(_runTrashAutoDelete());
                      });
                },
                onLock: () {
                  Navigator.of(context).pop();
                  widget.onLockVault?.call();
                },
                onReset: () {
                  Navigator.of(context).pop();
                  _showResetConfirmationDialog();
                },
              ),
              body: Stack(
                fit: StackFit.expand,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            SensusSpacing.lg,
                            SensusSpacing.md,
                            SensusSpacing.lg,
                            SensusSpacing.sm,
                          ),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: SensusBreakpoints.compactMaxWidth,
                              ),
                              child: PillSearchBar(
                                isSearchActive: _isSearchActive,
                                hintText: _searchHint,
                                controller: _searchController,
                                focusNode: _searchFocusNode,
                                onLeadingPressed: () {
                                  if (_isSearchActive) {
                                    _closeSearchOverlay();
                                  } else {
                                    _scaffoldKey.currentState?.openDrawer();
                                  }
                                },
                                onTap: _openSearchOverlay,
                                onChanged: (value) {
                                  _searchDebounceTimer?.cancel();
                                  if (value.isEmpty) {
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                  } else {
                                    _searchDebounceTimer = Timer(
                                      const Duration(milliseconds: 150),
                                      () {
                                        if (mounted) {
                                          setState(() {
                                            _searchQuery = value;
                                          });
                                        }
                                      },
                                    );
                                  }
                                },
                                trailingActions: [
                                  if (widget.repository
                                      is EncryptedNotesRepository)
                                    SyncIndicatorButton(
                                      syncService:
                                          (widget.repository
                                                  as EncryptedNotesRepository)
                                              .syncService,
                                    ),
                                  IconButton(
                                    key: const ValueKey('sort_button'),
                                    icon: const Icon(Icons.sort_rounded),
                                    tooltip: 'Sort notes',
                                    onPressed: () {
                                      NoteSortBottomSheet.show(
                                        context: context,
                                        currentOption: _sortOption,
                                        currentDirection: _sortDirection,
                                        onOptionSelected: (option) {
                                          setState(() {
                                            _sortOption = option;
                                            _sortDirection =
                                                option.defaultDirection;
                                          });
                                        },
                                        onDirectionSelected: (direction) {
                                          setState(() {
                                            _sortDirection = direction;
                                          });
                                        },
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: Durations.medium1,
                            layoutBuilder: (currentChild, previousChildren) =>
                                Stack(
                                  alignment: Alignment.topCenter,
                                  fit: StackFit.expand,
                                  children: [
                                    ...previousChildren,
                                    if (currentChild != null) currentChild,
                                  ],
                                ),
                            child: KeyedSubtree(
                              key: ValueKey(_currentFolder),
                              child: AnimatedBuilder(
                                animation: _searchFadeAnimation,
                                builder: (context, child) {
                                  if (_searchFadeAnimation.value == 0) {
                                    return _buildNotesView(
                                      notes: folderNotes,
                                      isSearching: false,
                                      theme: theme,
                                    );
                                  }
                                  if (_searchFadeAnimation.value == 1) {
                                    return Container(
                                      color: theme.colorScheme.surface,
                                      child: _buildNotesView(
                                        notes: filteredNotes,
                                        isSearching: _searchQuery.isNotEmpty,
                                        theme: theme,
                                      ),
                                    );
                                  }
                                  return Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Opacity(
                                        opacity: 1 - _searchFadeAnimation.value,
                                        child: _buildNotesView(
                                          notes: folderNotes,
                                          isSearching: false,
                                          theme: theme,
                                        ),
                                      ),
                                      Opacity(
                                        opacity: _searchFadeAnimation.value,
                                        child: Container(
                                          color: theme.colorScheme.surface,
                                          child: _buildNotesView(
                                            notes: filteredNotes,
                                            isSearching:
                                                _searchQuery.isNotEmpty,
                                            theme: theme,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: !_isFabExpanded,
                      child: AnimatedOpacity(
                        duration: Durations.short4,
                        curve: Easing.standard,
                        opacity: _isFabExpanded ? 1 : 0,
                        child: ModalBarrier(
                          color: theme.colorScheme.scrim,
                          dismissible: true,
                          onDismiss: () {
                            _fabKey.currentState?.close();
                          },
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: SensusSpacing.lg,
                    bottom:
                        MediaQuery.paddingOf(context).bottom + SensusSpacing.lg,
                    child: FloatingNoteToolbar(
                      isVisible: _isSelectionMode,
                      selectedCount: _selectedNoteIds.length,
                      totalCount: activeNotes.length,
                      currentFolder: _currentFolder,
                      isAllPinned: isAllPinned,
                      isSomePinned: isSomePinned,
                      onClearSelection: _exitSelectionMode,
                      onToggleSelectAll: () => _toggleSelectAll(activeNotes),
                      onPinPressed: _handlePinPressed,
                      onArchivePressed: _handleArchivePressed,
                      onTrashPressed: _handleTrashPressed,
                    ),
                  ),
                  Positioned(
                    right: SensusSpacing.lg,
                    bottom:
                        MediaQuery.paddingOf(context).bottom + SensusSpacing.lg,
                    child: ExpandableFab(
                      key: _fabKey,
                      repository: widget.repository,
                      onExpansionChanged: (expanded) {
                        setState(() {
                          _isFabExpanded = expanded;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
