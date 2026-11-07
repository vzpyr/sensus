import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../controllers/note_editor_controller.dart';
import '../controllers/note_search_controller.dart';
import '../models/models.dart';
import '../navigation/dual_origin_page_route.dart';
import '../navigation/note_card_registry.dart';
import '../repositories/notes_repository.dart';
import '../services/clipboard_paste_service.dart';
import '../services/link_preview_service.dart';
import '../theme/sensus_tokens.dart';
import '../utils/image_utils.dart';
import '../utils/note_transfer_actions.dart';
import '../widgets/widgets.dart';

class NoteEditorScreen extends StatefulWidget {
  final Note? initialNote;
  final NotesRepository repository;
  final NoteAddOption? initialAddOption;
  final ClipboardPasteService? clipboardPasteService;
  final LinkPreviewService? linkPreviewService;

  const NoteEditorScreen({
    super.key,
    this.initialNote,
    required this.repository,
    this.initialAddOption,
    this.clipboardPasteService,
    this.linkPreviewService,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final NoteEditorController _controller;
  late final ScrollController _scrollController;
  final GlobalKey _titleKey = GlobalKey();
  final Map<String, GlobalKey> _blockKeys = {};

  bool _isPopping = false;
  EditorBarMode _barMode = EditorBarMode.collapsed;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _controller = NoteEditorController(
      repository: widget.repository,
      initialNote: widget.initialNote,
      initialAddOption: widget.initialAddOption,
      clipboardPasteService: widget.clipboardPasteService,
      linkPreviewService: widget.linkPreviewService,
    );
    _controller.addListener(_onControllerChanged);
    _controller.searchController.onActiveMatchChanged = _scrollToActiveMatch;
    _controller.onShowMessage = (message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    };
    _controller.onAttachmentError = (kind, error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not add $kind: $error')));
    };
    _controller.onRemoteDelete = () {
      if (!mounted || _isPopping) return;
      _isPopping = true;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Note deleted remotely')));
      Navigator.of(context).pop();
    };
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  GlobalKey _getBlockKey(String blockId) {
    return _blockKeys.putIfAbsent(blockId, () => GlobalKey());
  }

  void _scrollToActiveMatch(NoteSearchMatch match) {
    if (!mounted) return;

    if (match.targetType == NoteSearchTargetType.title) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: Durations.medium2,
          curve: Easing.standard,
        );
      }
      return;
    }

    final targetContext = _blockKeys[match.blockId]?.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        alignment: 0.25,
        duration: Durations.medium2,
        curve: Easing.standard,
      );
    } else if (_scrollController.hasClients) {
      final blockIndex = _controller.blocks.indexWhere(
        (b) => b.id == match.blockId,
      );
      if (blockIndex >= 0 && _controller.blocks.isNotEmpty) {
        final maxScroll = _scrollController.position.maxScrollExtent;
        final targetOffset =
            ((blockIndex + 0.5) / _controller.blocks.length * maxScroll).clamp(
              0.0,
              maxScroll,
            );
        _scrollController.animateTo(
          targetOffset,
          duration: Durations.medium2,
          curve: Easing.standard,
        );
      }
    }
  }

  Future<void> _handleBack() async {
    if (_isPopping) return;
    _isPopping = true;
    FocusScope.of(context).unfocus();

    final note = _controller.commitNote();
    if (note != null) {
      NoteCardRegistry.instance.hideNote(note.id);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final endRect = NoteCardRegistry.instance.getRect(note.id);
      if (endRect != null) {
        final theme = Theme.of(context);
        final noteColor = NoteColorPresets.resolveColor(
          note.colorValue,
          theme.brightness,
        );
        final cardColor = noteColor ?? theme.colorScheme.surfaceContainerLow;
        Navigator.of(context).pop(
          DualOriginPopConfig(
            endRect: endRect,
            endColor: cardColor,
            endShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SensusSpacing.md),
            ),
            endClosedChild: NoteCard(note: note),
          ),
        );
        return;
      }
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _showNoteInfo() {
    FocusScope.of(context).unfocus();
    NoteInfoBottomSheet.show(
      context: context,
      createdAt: _controller.createdAt,
      updatedAt: _controller.updatedAt,
    );
  }

  void _archiveNote() {
    if (_isPopping) return;
    _isPopping = true;
    FocusScope.of(context).unfocus();

    final isArchived = _controller.folder == NoteFolder.archive;
    final noteId = _controller.noteId;
    final repository = widget.repository;
    final previousFolder = isArchived ? NoteFolder.archive : NoteFolder.notes;

    _controller.archiveNote(
      onDone: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isArchived ? 'Note unarchived' : 'Note archived'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                repository.updateNotesFolder([noteId], previousFolder);
              },
            ),
          ),
        );
        Navigator.of(context).pop();
      },
    );
  }

  void _deleteNote() {
    if (_isPopping) return;
    _isPopping = true;
    FocusScope.of(context).unfocus();

    final isTrash = _controller.folder == NoteFolder.trash;
    final previousFolder = _controller.folder;
    final noteId = _controller.noteId;
    final repository = widget.repository;

    _controller.deleteNote(
      onDone: () {
        if (!mounted) return;
        if (!isTrash) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Note moved to trash'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  repository.updateNotesFolder([noteId], previousFolder);
                },
              ),
            ),
          );
        }
        Navigator.of(context).pop();
      },
    );
  }

  void _togglePin() {
    _controller.togglePin();
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_controller.isPinned ? 'Note pinned' : 'Note unpinned'),
        action: SnackBarAction(label: 'Undo', onPressed: _togglePin),
      ),
    );
  }

  void _showNoteOptionsModal() {
    FocusScope.of(context).unfocus();
    NoteOptionsSheet.show(
      context: context,
      isPinned: _controller.isPinned,
      isArchived: _controller.folder == NoteFolder.archive,
      isTrash: _controller.folder == NoteFolder.trash,
      onTogglePin: _togglePin,
      onClone: _controller.cloneNote,
      onExport: () {
        if (!_controller.hasContent) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cannot export empty note')),
          );
          return;
        }
        _controller.saveCurrentNote();
        NoteTransferActions.exportNote(
          context: context,
          title: _controller.titleController.text.trim(),
          blocks: _controller.blocks,
          labels: _controller.labels,
          loadBlobBytes: widget.repository.readBlobBytes,
          onShowMessage: (msg) {
            if (!mounted) return;
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(msg)));
          },
        );
      },
      onArchive: _archiveNote,
      onDelete: _deleteNote,
    );
  }

  void _showLabelsModal() {
    FocusScope.of(context).unfocus();
    final suggestions =
        widget.repository
            .getAllNotes()
            .expand((note) => note.labels)
            .toSet()
            .difference(_controller.labels.toSet())
            .toList()
          ..sort();
    NoteLabelsSheet.show(
      context: context,
      labels: _controller.labels,
      suggestions: suggestions,
      onChanged: _controller.setLabels,
    );
  }

  void _openAddModal() {
    NoteAddBottomSheet.show(
      context: context,
      onOptionSelected: _controller.handleAddOption,
    );
  }

  void _showBackgroundModal() {
    NoteBackgroundBottomSheet.show(
      context: context,
      currentColorValue: _controller.colorValue,
      currentImageBlobId: _controller.imageBlobId,
      storeBlob: widget.repository.storeBlob,
      onColorSelected: _controller.setColorValue,
      onImageSelected: _controller.setImageBlobId,
      onImageRemoved: () => _controller.setImageBlobId(null),
    );
  }

  void _insertTextBlockAfter(int index) {
    _controller.insertTextBlockAfter(
      index,
      onFocused: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && index + 1 < _controller.blocks.length) {
            final nextBlock = _controller.blocks[index + 1];
            final targetCtrl = _controller.getTextController(nextBlock);
            targetCtrl.selection = const TextSelection.collapsed(offset: 0);
            _controller.getTextFocusNode(nextBlock).requestFocus();
            SystemChannels.textInput.invokeMethod<void>('TextInput.show');
          }
        });
      },
    );
  }

  Widget _buildBlockTile(
    NoteBlock block,
    int index,
    double? viewportHeight,
    Color? resolvedColor,
  ) {
    final isText = block.type == NoteBlockType.text;
    return NoteBlockTile(
      block: block,
      tileKey: _getBlockKey(block.id),
      index: index,
      blockCount: _controller.blocks.length,
      viewportHeight: viewportHeight,
      isOnlyBlock:
          _controller.blocks.length == 1 &&
          _controller.blocks.first.id == block.id,
      hasBackgroundImage: _controller.imageBlobId != null,
      storeBlob: widget.repository.storeBlob,
      loadBlobBytes: widget.repository.readBlobBytes,
      textController: isText ? _controller.getTextController(block) : null,
      textFocusNode: isText ? _controller.getTextFocusNode(block) : null,
      contentInsertionConfiguration: isText
          ? _controller.contentInsertionConfiguration(block)
          : null,
      backgroundColor: resolvedColor,
      searchController: _controller.searchController,
      onBlockChanged: (updated) {
        final prev = _controller.blocks[index];
        if (LinkPreviewService.previewsEnabled.value &&
            prev.type == NoteBlockType.text &&
            prev.linkPreview != null &&
            !prev.linkPreview!.isDismissed &&
            updated.text.endsWith('\n') &&
            !prev.text.endsWith('\n')) {
          final cleanText = updated.text.substring(0, updated.text.length - 1);
          final ctrl = _controller.getTextController(prev);
          ctrl.value = TextEditingValue(
            text: cleanText,
            selection: TextSelection.collapsed(offset: cleanText.length),
          );
          _controller.updateBlock(index, prev.copyWith(text: cleanText));
          _insertTextBlockAfter(index);
          return;
        }
        _controller.updateBlock(index, updated);
      },
      onBlockDeleted: _controller.removeBlockAt,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolvedColor = NoteColorPresets.resolveColor(
      _controller.colorValue,
      theme.brightness,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: resolvedColor ?? theme.colorScheme.surface,
        appBar: NoteEditorAppBar(
          backgroundColor: resolvedColor,
          isImportingMedia: _controller.isImportingMedia,
          onBack: _handleBack,
          repository: widget.repository,
          onFlush: _controller.flushCurrentState,
          onShowLabels: _showLabelsModal,
          onShowInfo: _showNoteInfo,
          onShowOptions: _showNoteOptionsModal,
        ),
        body: SafeArea(
          top: false,
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final viewportHeight = constraints.maxHeight;
                        return ReorderableListView.builder(
                          scrollController: _scrollController,
                          scrollCacheExtent: const ScrollCacheExtent.pixels(
                            250.0,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: SensusSpacing.xl,
                            vertical: SensusSpacing.sm,
                          ),
                          header: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_controller.imageBlobId != null &&
                                  _controller.imageBlobId!.trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: SensusSpacing.lg,
                                  ),
                                  child: EditorContentWidth(
                                    child: Card(
                                      clipBehavior: Clip.antiAlias,
                                      child: NoteImageAttachment(
                                        blobId: _controller.imageBlobId!,
                                        loadBlobBytes:
                                            widget.repository.readBlobBytes,
                                        fit: BoxFit.fitWidth,
                                        cacheWidth: editorImageCacheWidth,
                                      ),
                                    ),
                                  ),
                                ),
                              TextField(
                                key: _titleKey,
                                controller: _controller.titleController,
                                onChanged: (_) =>
                                    _controller.scheduleAutoSave(),
                                maxLines: 1,
                                textInputAction: TextInputAction.next,
                                style: theme.textTheme.headlineMedium,
                                decoration: const InputDecoration.collapsed(
                                  hintText: 'Title',
                                ),
                                contentInsertionConfiguration:
                                    ContentInsertionConfiguration(
                                      onContentInserted: _controller
                                          .insertKeyboardContentAfterTitle,
                                    ),
                              ),
                              const SizedBox(height: SensusSpacing.md),
                            ],
                          ),
                          footer: GestureDetector(
                            key: const ValueKey('editor_footer'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              final blocks = _controller.blocks;
                              if (blocks.isNotEmpty &&
                                  blocks.last.type == NoteBlockType.text &&
                                  (!LinkPreviewService.previewsEnabled.value ||
                                      blocks.last.linkPreview == null ||
                                      blocks.last.linkPreview!.isDismissed)) {
                                final ctrl = _controller.getTextController(
                                  blocks.last,
                                );
                                ctrl.selection = TextSelection.collapsed(
                                  offset: ctrl.text.length,
                                );
                                _controller
                                    .getTextFocusNode(blocks.last)
                                    .requestFocus();
                                SystemChannels.textInput.invokeMethod<void>(
                                  'TextInput.show',
                                );
                              } else {
                                _controller.insertBlock(
                                  NoteBlock(
                                    id: const Uuid().v4(),
                                    type: NoteBlockType.text,
                                    text: '',
                                  ),
                                );
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (mounted &&
                                      _controller.blocks.isNotEmpty) {
                                    final last = _controller.blocks.last;
                                    _controller
                                        .getTextFocusNode(last)
                                        .requestFocus();
                                    SystemChannels.textInput.invokeMethod<void>(
                                      'TextInput.show',
                                    );
                                  }
                                });
                              }
                            },
                            child: SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.45,
                            ),
                          ),
                          buildDefaultDragHandles: false,
                          itemCount: _controller.blocks.length,
                          proxyDecorator: (child, index, animation) {
                            return Material(
                              color: resolvedColor ?? theme.colorScheme.surface,
                              child: child,
                            );
                          },
                          onReorderItem: _controller.reorderBlocks,
                          itemBuilder: (context, index) {
                            final block = _controller.blocks[index];
                            final tile = _buildBlockTile(
                              block,
                              index,
                              viewportHeight,
                              resolvedColor,
                            );
                            if (block.type == NoteBlockType.text) {
                              return KeyedSubtree(
                                key: ValueKey(block.id),
                                child: tile,
                              );
                            }
                            return ReorderableDelayedDragStartListener(
                              key: ValueKey(block.id),
                              index: index,
                              child: tile,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
              Positioned(
                left: SensusSpacing.lg,
                right: SensusSpacing.lg,
                bottom: SensusSpacing.lg,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    EditorUndoRedoBar(
                      history: _controller.history,
                      contentFocusNode: _controller.activeTextFocusNode,
                      onUndo: _controller.undo,
                      onRedo: _controller.redo,
                    ),
                    const SizedBox(height: SensusSpacing.sm),
                    EditorFormatBar(
                      controller: _controller.activeTextController,
                      contentFocusNode: _controller.activeTextFocusNode,
                      mode: _barMode,
                      searchController: _controller.searchController,
                      onSearchQueryChanged:
                          _controller.handleSearchQueryChanged,
                      backgroundColor: resolvedColor,
                      onModeChanged: (mode) {
                        setState(() {
                          _barMode = mode;
                        });
                        if (mode != EditorBarMode.search) {
                          _controller.searchController.clearSearch();
                          _controller.syncTextControllersToBlocks();
                        }
                      },
                      onBackgroundPressed: _showBackgroundModal,
                      onAddPressed: _openAddModal,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
