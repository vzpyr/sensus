import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../models/note.dart';
import '../models/note_sort_option.dart';
import '../repositories/notes_repository.dart';
import '../services/link_preview_service.dart';
import '../services/trash_auto_delete_service.dart';
import '../utils/markdown_importer.dart';
import '../utils/note_exporter.dart';
import '../widgets/app_drawer.dart';
import '../widgets/empty_notes_view.dart';
import '../widgets/expandable_fab.dart';
import '../widgets/floating_note_toolbar.dart';
import '../widgets/note_masonry_grid.dart';
import '../widgets/note_sort_bottom_sheet.dart';
import '../widgets/pill_search_bar.dart';
import '../widgets/sync_indicator_button.dart';
import 'settings_screen.dart';
import '../repositories/encrypted_notes_repository.dart';
import '../theme/sensus_tokens.dart';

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
      if (_selectedNoteIds.contains(id)) {
        _selectedNoteIds.remove(id);
      } else {
        _selectedNoteIds.add(id);
      }
    });
  }

  void _onNoteToggle(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedNoteIds.contains(id)) {
        _selectedNoteIds.remove(id);
      } else {
        _selectedNoteIds.add(id);
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedNoteIds.clear();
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
      SnackBar(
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

    widget.repository.updateNotesFolder(targetIds, NoteFolder.notes);
    _exitSelectionMode();
    messenger.showSnackBar(
      SnackBar(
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
        SnackBar(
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
        SnackBar(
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
      padding: EdgeInsets.fromLTRB(
        SensusSpacing.lg,
        SensusSpacing.sm,
        SensusSpacing.lg,
        MediaQuery.paddingOf(context).bottom + SensusSpacing.xxl,
      ),
    );
  }

  void _showResetConfirmationDialog() {
    final theme = Theme.of(context);
    showDialog<void>(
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
                widget.onResetVault?.call();
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportAllNotes() async {
    final notes = widget.repository.getAllNotes();
    if (notes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No notes to export'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      final payload = await NoteExporter.exportAllNotes(notes: notes);
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      final file = payload.toXFile();
      await SharePlatform.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [payload.fileName],
          subject: 'Sensus Notes Export',
          sharePositionOrigin: origin,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to export notes: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _importMarkdownFiles() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['md'],
      );
      if (result.isEmpty) return;

      var importedCount = 0;
      for (final file in result) {
        try {
          final rawText = utf8.decode(
            await file.readAsBytes(),
            allowMalformed: true,
          );
          await widget.repository.saveNote(
            MarkdownImporter.createNoteFromMarkdown(
              markdown: rawText,
              fallbackTitle: file.name,
            ),
          );
          importedCount++;
        } catch (_) {
          continue;
        }
      }

      if (!mounted) return;
      if (importedCount == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to import notes'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            importedCount == 1
                ? 'Imported 1 note'
                : 'Imported $importedCount notes',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to import notes: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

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
