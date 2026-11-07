import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:flutter/services.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:uuid/uuid.dart';

import '../controllers/note_editor_history.dart';
import '../controllers/note_search_controller.dart';
import '../controllers/rich_markdown_editing_controller.dart';
import '../models/format_state.dart';
import '../models/note.dart';
import '../models/note_editor_snapshot.dart';
import '../models/note_attachment.dart';
import '../models/note_block.dart';
import '../models/note_checklist_item.dart';
import '../models/note_color_presets.dart';
import '../models/note_drawing.dart';
import '../models/note_table.dart';
import '../navigation/dual_origin_page_route.dart';
import '../navigation/note_card_registry.dart';
import '../repositories/notes_repository.dart';
import '../services/clipboard_paste_service.dart';
import '../utils/attachment_builder.dart';
import '../utils/clipboard_paste_platform.dart';
import '../utils/image_utils.dart';
import '../utils/note_exporter.dart';
import '../utils/search_highlight_helper.dart';
import '../widgets/editor_content_width.dart';
import '../widgets/editor_format_bar.dart';
import '../widgets/editor_undo_redo_bar.dart';
import '../widgets/note_add_bottom_sheet.dart';
import '../widgets/note_background_bottom_sheet.dart';
import '../widgets/note_block_tile.dart';
import '../widgets/note_card.dart';
import '../widgets/note_image_attachment.dart';
import '../widgets/note_info_bottom_sheet.dart';
import '../widgets/note_labels_sheet.dart';
import '../widgets/note_options_sheet.dart';
import '../widgets/sync_indicator_button.dart';
import '../repositories/encrypted_notes_repository.dart';
import '../services/link_preview_service.dart';
import '../theme/sensus_tokens.dart';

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
  late final SearchHighlightEditingController _titleController;
  late final NoteSearchController _searchController;
  late final ScrollController _scrollController;
  final GlobalKey _titleKey = GlobalKey();
  final Map<String, GlobalKey> _blockKeys = {};
  final Map<String, RichMarkdownEditingController> _textControllers = {};
  final Map<String, FocusNode> _textFocusNodes = {};
  RichMarkdownEditingController? _fallbackController;
  FocusNode? _fallbackFocusNode;
  late final String _noteId;
  late final DateTime _createdAt;
  late DateTime _updatedAt;
  Timer? _autoSaveTimer;
  late final ClipboardPasteService _clipboardPasteService;
  late final LinkPreviewService _linkPreviewService;
  final Map<String, Timer> _linkPreviewTimers = {};
  late NoteFolder _folder;
  DateTime? _trashedAt;
  late bool _isPinned;
  late List<String> _labels;
  int? _colorValue;
  String? _imageBlobId;
  late List<NoteBlock> _blocks;
  String? _activeBlockId;
  bool _isDirty = false;
  bool _isFinished = false;
  bool _isPopping = false;
  bool _isImportingMedia = false;
  bool _isDisposed = false;
  EditorBarMode _barMode = EditorBarMode.collapsed;
  late final NoteEditorHistory _history;

  @override
  void initState() {
    super.initState();
    _noteId = widget.initialNote?.id ?? const Uuid().v4();
    _createdAt =
        widget.initialNote?.createdAt.toUtc() ?? DateTime.now().toUtc();
    _updatedAt = widget.initialNote?.updatedAt.toUtc() ?? _createdAt;
    _clipboardPasteService =
        widget.clipboardPasteService ?? const ClipboardPasteService();
    _linkPreviewService = widget.linkPreviewService ?? LinkPreviewService();
    _folder = widget.initialNote?.folder ?? NoteFolder.notes;
    _trashedAt = widget.initialNote?.trashedAt;
    _isPinned = widget.initialNote?.isPinned ?? false;
    _labels = List<String>.from(widget.initialNote?.labels ?? const []);
    _colorValue = widget.initialNote?.colorValue;
    _imageBlobId = widget.initialNote?.imageBlobId;

    if (widget.initialNote != null && widget.initialNote!.blocks.isNotEmpty) {
      _blocks = List<NoteBlock>.from(widget.initialNote!.blocks);
    } else {
      _blocks = [
        NoteBlock(
          id: const Uuid().v4(),
          type: NoteBlockType.text,
          text: widget.initialNote?.content ?? '',
        ),
      ];
    }
    _activeBlockId = _blocks.first.id;

    _titleController = SearchHighlightEditingController(
      text: widget.initialNote?.title ?? '',
    );
    _scrollController = ScrollController();
    _searchController = NoteSearchController();
    _searchController.addListener(_onSearchStateChanged);
    _searchController.onActiveMatchChanged = _scrollToActiveMatch;

    if (widget.repository is ChangeNotifier) {
      (widget.repository as ChangeNotifier).addListener(_onRepositoryUpdated);
    }

    addClipboardPasteListener(_nativePasteHandler);
    LinkPreviewService.previewsEnabled.addListener(_onPreviewsEnabledChanged);

    if (LinkPreviewService.previewsEnabled.value) {
      for (final block in _blocks) {
        if (block.type == NoteBlockType.text &&
            block.linkPreview == null &&
            block.text.trim().isNotEmpty) {
          _checkLinkPreview(block.id, block.text);
        }
      }
    }

    if (widget.initialAddOption != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _handleAddOption(widget.initialAddOption!);
        }
      });
    }
    _history = NoteEditorHistory(
      repository: widget.repository,
      onCapture: _pushHistorySnapshot,
    );
    _pushHistorySnapshot();
  }

  RichMarkdownEditingController _getTextController(NoteBlock block) {
    var controller = _textControllers[block.id];
    if (controller == null) {
      controller = RichMarkdownEditingController(markdown: block.text);
      if (_searchController.searchQuery.trim().isNotEmpty) {
        controller.syncSearch(
          query: _searchController.searchQuery,
          activeRange: _searchController.activeMatchFor(block.id),
        );
      }
      _textControllers[block.id] = controller;
    }
    return controller;
  }

  FocusNode _getTextFocusNode(NoteBlock block) {
    var node = _textFocusNodes[block.id];
    if (node == null) {
      node = FocusNode();
      node.onKeyEvent = (focusNode, event) {
        if (event is KeyDownEvent) {
          if (_isPasteShortcut(event)) {
            _handlePasteShortcut(block);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.backspace) {
            final idx = _blocks.indexWhere((b) => b.id == block.id);
            if (idx > 0 && _blocks.length > 1) {
              final ctrl = _getTextController(block);
              if (ctrl.text.isEmpty &&
                  ctrl.selection.isCollapsed &&
                  ctrl.selection.baseOffset == 0) {
                _removeBlockAt(idx);
                return KeyEventResult.handled;
              }
            }
          }
        }
        return KeyEventResult.ignored;
      };
      node.addListener(() {
        if (node!.hasFocus) {
          setState(() {
            _activeBlockId = block.id;
          });
        }
      });
      _textFocusNodes[block.id] = node;
    }
    return node;
  }

  bool _isPasteShortcut(KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.keyV) return false;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isAltPressed) return false;
    return keyboard.isControlPressed || keyboard.isMetaPressed;
  }

  Future<void> _handlePasteShortcut(NoteBlock block) async {
    final result = await _clipboardPasteService.read();
    if (!mounted) return;

    switch (result) {
      case ClipboardPasteAttachments(:final attachments):
        await _insertAttachments(attachments, anchorId: block.id);
      case ClipboardPasteText(:final text):
        _pasteTextIntoBlock(block, text);
      case ClipboardPasteEmpty():
        break;
    }
  }

  Future<void> _insertAttachments(
    List<PastedAttachment> attachments, {
    String? anchorId,
  }) async {
    var anchor = anchorId;
    try {
      for (final pasted in attachments) {
        if (!mounted || _isDisposed) return;
        final block = await buildMediaBlock(
          name: pasted.name,
          bytes: pasted.bytes,
          mimeType: pasted.mimeType,
          storeBlob: widget.repository.storeBlob,
          isCancelled: () => !mounted || _isDisposed,
        );
        if (!mounted || _isDisposed) {
          final blobId = block?.attachment?.blobId;
          if (blobId != null && blobId.isNotEmpty) {
            unawaited(widget.repository.deleteBlob(blobId));
          }
          return;
        }
        if (block != null) {
          _insertBlock(block, anchorId: anchor);
          anchor = block.id;
        }
      }
    } catch (error) {
      if (mounted && !_isDisposed) {
        _showAttachmentError('attachment', error);
      }
    }
  }

  Future<void> _handleKeyboardContentInserted(
    NoteBlock block,
    KeyboardInsertedContent content,
  ) async {
    if (!content.hasData) return;
    final prepared = await PastedAttachment.fromKeyboardContent(content)
        .preparedForStorage();
    if (!mounted) return;
    await _insertAttachments([prepared], anchorId: block.id);
  }

  ContentInsertionConfiguration _contentInsertionConfiguration(
    NoteBlock block,
  ) {
    return ContentInsertionConfiguration(
      onContentInserted: (content) =>
          _handleKeyboardContentInserted(block, content),
    );
  }

  Future<void> _insertKeyboardContentAfterTitle(
    KeyboardInsertedContent content,
  ) async {
    if (!content.hasData) return;
    final prepared = await PastedAttachment.fromKeyboardContent(content)
        .preparedForStorage();
    if (!mounted) return;
    final firstText = _blocks
        .where((b) => b.type == NoteBlockType.text)
        .firstOrNull;
    await _insertAttachments([prepared], anchorId: firstText?.id);
  }

  void _pasteTextIntoBlock(NoteBlock block, String text) {
    final index = _blocks.indexWhere((b) => b.id == block.id);
    if (index < 0) return;
    final controller = _getTextController(block);
    final current = controller.text;
    final selection = controller.selection;
    final start = selection.isValid ? selection.start : current.length;
    final end = selection.isValid ? selection.end : current.length;
    final updated = current.replaceRange(start, end, text);
    controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + text.length),
    );
    _blocks[index] = block.copyWith(text: updated);
    _checkLinkPreview(block.id, updated, immediate: true);
  }

  void _checkLinkPreview(
    String blockId,
    String text, {
    bool immediate = false,
  }) {
    if (!LinkPreviewService.previewsEnabled.value) return;
    final url = _linkPreviewService.extractFirstUrl(text);
    final index = _blocks.indexWhere((b) => b.id == blockId);
    if (index < 0) return;
    final currentBlock = _blocks[index];

    if (url == null) {
      _linkPreviewTimers.remove(blockId)?.cancel();
      if (currentBlock.linkPreview != null) {
        setState(() {
          _blocks[index] = currentBlock.copyWith(clearLinkPreview: true);
        });
        _scheduleAutoSave();
      }
      return;
    }

    if (currentBlock.linkPreview != null &&
        currentBlock.linkPreview!.url == url) {
      return;
    }

    _linkPreviewTimers.remove(blockId)?.cancel();

    if (immediate) {
      _fetchAndApplyLinkPreview(blockId, url);
    } else {
      _linkPreviewTimers[blockId] = Timer(
        const Duration(milliseconds: 600),
        () => _fetchAndApplyLinkPreview(blockId, url),
      );
    }
  }

  Future<void> _fetchAndApplyLinkPreview(String blockId, String url) async {
    final preview = await _linkPreviewService.fetchMetadata(url);
    if (!mounted) return;
    final index = _blocks.indexWhere((b) => b.id == blockId);
    if (index < 0) return;
    final currentBlock = _blocks[index];
    if (_linkPreviewService.extractFirstUrl(currentBlock.text) != url) return;

    setState(() {
      _blocks[index] = preview != null
          ? currentBlock.copyWith(linkPreview: preview)
          : currentBlock.copyWith(clearLinkPreview: true);
    });
    _scheduleAutoSave();
  }

  RichMarkdownEditingController get _activeTextController {
    final textBlocks = _blocks.where((b) => b.type == NoteBlockType.text);
    if (textBlocks.isNotEmpty) {
      final active = textBlocks.firstWhere(
        (b) => b.id == _activeBlockId,
        orElse: () => textBlocks.first,
      );
      return _getTextController(active);
    }
    _fallbackController ??= RichMarkdownEditingController();
    return _fallbackController!;
  }

  FocusNode get _activeTextFocusNode {
    final textBlocks = _blocks.where((b) => b.type == NoteBlockType.text);
    if (textBlocks.isNotEmpty) {
      final active = textBlocks.firstWhere(
        (b) => b.id == _activeBlockId,
        orElse: () => textBlocks.first,
      );
      return _getTextFocusNode(active);
    }
    _fallbackFocusNode ??= FocusNode();
    return _fallbackFocusNode!;
  }

  void _syncTextControllersToBlocks() {
    for (int i = 0; i < _blocks.length; i++) {
      if (_blocks[i].type == NoteBlockType.text) {
        final ctrl = _textControllers[_blocks[i].id];
        if (ctrl != null) {
          _blocks[i] = _blocks[i].copyWith(text: ctrl.toMarkdown());
        }
      }
    }
  }

  late final void Function() _nativePasteHandler = _onNativePaste;

  void _onNativePaste() {
    if (!mounted) return;
    _pasteIntoActiveBlock();
  }

  Future<void> _pasteIntoActiveBlock() async {
    final block = _blocks.firstWhere(
      (b) => b.id == _activeBlockId && b.type == NoteBlockType.text,
      orElse: () => _blocks.firstWhere(
        (b) => b.type == NoteBlockType.text,
        orElse: () => _blocks.first,
      ),
    );
    await _handlePasteShortcut(block);
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (widget.repository is ChangeNotifier) {
      (widget.repository as ChangeNotifier).removeListener(
        _onRepositoryUpdated,
      );
    }
    _autoSaveTimer?.cancel();
    LinkPreviewService.previewsEnabled.removeListener(
      _onPreviewsEnabledChanged,
    );
    for (final timer in _linkPreviewTimers.values) {
      timer.cancel();
    }
    _linkPreviewTimers.clear();
    removeClipboardPasteListener(_nativePasteHandler);
    _commitNote();
    _scrollController.dispose();
    _searchController.removeListener(_onSearchStateChanged);
    _searchController.dispose();
    _titleController.dispose();
    _fallbackController?.dispose();
    _fallbackFocusNode?.dispose();
    for (final ctrl in _textControllers.values) {
      ctrl.dispose();
    }
    for (final node in _textFocusNodes.values) {
      node.dispose();
    }
    _history.dispose();
    super.dispose();
  }

  void _onPreviewsEnabledChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  DateTime _getMonotonicUpdatedAt() {
    final now = DateTime.now().toUtc();
    return (_updatedAt.isAfter(now) || _updatedAt.isAtSameMomentAs(now))
        ? _updatedAt.add(const Duration(milliseconds: 1))
        : now;
  }

  bool get _hasContent {
    _syncTextControllersToBlocks();
    final title = _titleController.text.trim();
    return title.isNotEmpty ||
        _blocks.any((b) {
          if (b.type == NoteBlockType.text) return b.text.trim().isNotEmpty;
          if (b.type == NoteBlockType.checklist) return b.checklist.isNotEmpty;
          if (b.type == NoteBlockType.table) return b.table != null;
          if (b.type == NoteBlockType.drawing) {
            return b.drawing != null && b.drawing!.strokes.isNotEmpty;
          }
          if (b.type == NoteBlockType.attachment) {
            return b.attachment != null && b.attachment!.blobId.isNotEmpty;
          }
          return false;
        }) ||
        (_imageBlobId != null && _imageBlobId!.isNotEmpty);
  }

  Note? _buildCurrentNote() {
    if (!_hasContent) {
      return null;
    }

    _updatedAt = _getMonotonicUpdatedAt();
    return Note(
      id: _noteId,
      title: _titleController.text.trim(),
      blocks: List<NoteBlock>.from(_blocks),
      createdAt: _createdAt,
      updatedAt: _updatedAt,
      folder: _folder,
      isPinned: _isPinned,
      labels: List<String>.from(_labels),
      colorValue: _colorValue,
      imageBlobId: _imageBlobId,
      trashedAt: _trashedAt,
    );
  }

  Future<void> _flushCurrentState() async {
    if (_isFinished || !_isDirty) return;
    _autoSaveTimer?.cancel();
    final note = _buildCurrentNote();
    if (note != null) {
      _isDirty = false;
      await widget.repository.saveNote(note);
    }
  }

  GlobalKey _getBlockKey(String blockId) {
    return _blockKeys.putIfAbsent(blockId, () => GlobalKey());
  }

  void _onSearchStateChanged() {
    if (!mounted) return;
    _syncSearchToControllers();
    setState(() {});
  }

  void _handleSearchQueryChanged(String query) {
    _searchController.setSearchQuery(
      query,
      title: _titleController.text,
      blocks: _blocks,
    );
  }

  void _syncSearchToControllers() {
    _titleController.updateSearchHighlight(
      query: _searchController.searchQuery,
      activeRange: _searchController.activeMatchFor('title'),
      isTargetActive: _searchController.isTargetActive('title'),
    );
    for (final block in _blocks) {
      if (block.type == NoteBlockType.text) {
        final ctrl = _textControllers[block.id];
        if (ctrl != null) {
          ctrl.syncSearch(
            query: _searchController.searchQuery,
            activeRange: _searchController.activeMatchFor(block.id),
          );
        }
      }
    }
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
      final blockIndex = _blocks.indexWhere((b) => b.id == match.blockId);
      if (blockIndex >= 0 && _blocks.isNotEmpty) {
        final maxScroll = _scrollController.position.maxScrollExtent;
        final targetOffset = ((blockIndex + 0.5) / _blocks.length * maxScroll)
            .clamp(0.0, maxScroll);
        _scrollController.animateTo(
          targetOffset,
          duration: Durations.medium2,
          curve: Easing.standard,
        );
      }
    }
  }

  void _scheduleAutoSave() {
    if (_isFinished) return;
    _isDirty = true;
    if (_searchController.searchQuery.trim().isNotEmpty) {
      _syncTextControllersToBlocks();
      _searchController.updateDocument(
        title: _titleController.text,
        blocks: _blocks,
      );
      _syncSearchToControllers();
    }
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted && !_isFinished) {
        unawaited(_flushCurrentState());
      }
    });
  }

  Map<String, TextEditingValue> _collectTextSelections() {
    final selections = <String, TextEditingValue>{};
    for (final block in _blocks) {
      if (block.type == NoteBlockType.text) {
        final ctrl = _textControllers[block.id];
        if (ctrl != null) {
          selections[block.id] = ctrl.value;
        }
      }
    }
    return selections;
  }

  void _pushHistorySnapshot() {
    if (_isFinished || _history.isRestoring) return;
    final snapshot = NoteEditorSnapshot.fromCurrentState(
      title: _titleController.text,
      blocks: _blocks,
      activeBlockId: _activeBlockId,
      folder: _folder,
      isPinned: _isPinned,
      labels: _labels,
      colorValue: _colorValue,
      imageBlobId: _imageBlobId,
      trashedAt: _trashedAt,
      textSelections: _collectTextSelections(),
    );
    _history.pushSnapshot(snapshot);
  }

  void _restoreFromSnapshot(NoteEditorSnapshot snapshot) {
    _titleController.text = snapshot.title;
    _blocks = List<NoteBlock>.from(snapshot.blocks.map((b) => b.copyWith()));
    _activeBlockId = snapshot.activeBlockId;
    _folder = snapshot.folder;
    _isPinned = snapshot.isPinned;
    _labels = List<String>.from(snapshot.labels);
    _colorValue = snapshot.colorValue;
    _imageBlobId = snapshot.imageBlobId;
    _trashedAt = snapshot.trashedAt;

    for (final entry in snapshot.textSelections.entries) {
      final ctrl = _textControllers[entry.key];
      if (ctrl != null) {
        ctrl.value = entry.value;
      }
    }

    _syncSearchToControllers();
    _isDirty = true;
    setState(() {});
  }

  void _undo() {
    final snapshot = _history.undo();
    if (snapshot != null) {
      _restoreFromSnapshot(snapshot);
    }
  }

  void _redo() {
    final snapshot = _history.redo();
    if (snapshot != null) {
      _restoreFromSnapshot(snapshot);
    }
  }

  void _onRepositoryUpdated() {
    if (!mounted || _isFinished) return;
    final remoteNote = widget.repository
        .getAllNotes()
        .where((n) => n.id == _noteId)
        .firstOrNull;
    if (remoteNote == null) {
      if (widget.initialNote != null && !_isPopping) {
        _isPopping = true;
        _isFinished = true;
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Note deleted remotely')),
          );
          Navigator.of(context).pop();
        }
      }
      return;
    }

    final titleChanged = _titleController.text != remoteNote.title;
    final folderChanged = _folder != remoteNote.folder;
    final pinChanged = _isPinned != remoteNote.isPinned;
    final colorChanged = _colorValue != remoteNote.colorValue;
    final imageChanged = _imageBlobId != remoteNote.imageBlobId;
    final labelsChanged = !listEquals(_labels, remoteNote.labels);
    final blocksChanged = !listEquals(_blocks, remoteNote.blocks);

    if (!_isDirty) {
      if (titleChanged ||
          folderChanged ||
          pinChanged ||
          colorChanged ||
          imageChanged ||
          labelsChanged ||
          blocksChanged ||
          remoteNote.updatedAt.isAfter(_updatedAt)) {
        _updatedAt = remoteNote.updatedAt.toUtc();
        _folder = remoteNote.folder;
        _trashedAt = remoteNote.trashedAt;
        _isPinned = remoteNote.isPinned;
        _labels = List<String>.from(remoteNote.labels);
        _colorValue = remoteNote.colorValue;
        _imageBlobId = remoteNote.imageBlobId;

        if (titleChanged) {
          _titleController.text = remoteNote.title;
        }

        if (blocksChanged) {
          final remoteIds = remoteNote.blocks.map((b) => b.id).toSet();
          _blocks.removeWhere((b) {
            if (!remoteIds.contains(b.id)) {
              _textControllers.remove(b.id)?.dispose();
              _textFocusNodes.remove(b.id)?.dispose();
              return true;
            }
            return false;
          });

          _blocks = List<NoteBlock>.from(remoteNote.blocks);
          for (final b in _blocks) {
            if (b.type == NoteBlockType.text) {
              final ctrl = _textControllers[b.id];
              if (ctrl != null && ctrl.text != b.text) {
                ctrl.text = b.text;
              }
            }
          }
        }
        setState(() {});
      }
    } else {
      final currentBlockIds = _blocks.map((b) => b.id).toSet();
      final newRemoteBlocks = remoteNote.blocks
          .where((rb) => !currentBlockIds.contains(rb.id))
          .toList();
      if (newRemoteBlocks.isNotEmpty) {
        _blocks.addAll(newRemoteBlocks);
        setState(() {});
      }
    }
  }

  Note? _commitNote() {
    if (_isFinished) return null;
    _isFinished = true;
    _autoSaveTimer?.cancel();

    final existsInRepo = widget.repository.getAllNotes().any(
      (n) => n.id == _noteId,
    );

    final note = _buildCurrentNote();
    if (note == null) {
      if (existsInRepo) {
        widget.repository.deleteNote(_noteId);
      }
      return null;
    }

    if (!_isDirty && existsInRepo) {
      return widget.repository
              .getAllNotes()
              .where((n) => n.id == _noteId)
              .firstOrNull ??
          note;
    }

    widget.repository.saveNote(note);
    return note;
  }

  Future<void> _handleBack() async {
    if (_isPopping) return;
    _isPopping = true;
    FocusScope.of(context).unfocus();

    final note = _commitNote();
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
      createdAt: _createdAt,
      updatedAt: _updatedAt,
    );
  }

  void _cloneNote() {
    if (!_hasContent) return;
    _saveCurrentNote();

    final title = _titleController.text.trim();
    final now = DateTime.now().toUtc();
    final clonedNote = Note(
      id: const Uuid().v4(),
      title: title,
      blocks: List<NoteBlock>.from(_blocks),
      createdAt: now,
      updatedAt: now,
      folder: _folder,
      isPinned: _isPinned,
      labels: List<String>.from(_labels),
      colorValue: _colorValue,
      imageBlobId: _imageBlobId,
      trashedAt: _trashedAt,
    );
    widget.repository.saveNote(clonedNote);

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Note cloned')));
    }
  }

  void _archiveNote() {
    if (_isPopping) return;
    _isPopping = true;
    _isFinished = true;
    _autoSaveTimer?.cancel();
    FocusScope.of(context).unfocus();

    final existsInRepo = widget.repository.getAllNotes().any(
      (n) => n.id == _noteId,
    );

    final isArchived = _folder == NoteFolder.archive;
    _history.capture(() {
      _folder = isArchived ? NoteFolder.notes : NoteFolder.archive;
    });

    if (!_hasContent) {
      if (existsInRepo) {
        widget.repository.deleteNote(_noteId);
      }
    } else {
      _updatedAt = _getMonotonicUpdatedAt();
      final note = Note(
        id: _noteId,
        title: _titleController.text.trim(),
        blocks: List<NoteBlock>.from(_blocks),
        createdAt: _createdAt,
        updatedAt: _updatedAt,
        folder: _folder,
        isPinned: _isPinned,
        labels: List<String>.from(_labels),
        colorValue: _colorValue,
        imageBlobId: _imageBlobId,
      );
      widget.repository.saveNote(note);
    }

    if (mounted) {
      final previousFolder = isArchived ? NoteFolder.archive : NoteFolder.notes;
      final noteId = _noteId;
      final repository = widget.repository;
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
    }
  }

  void _deleteNote() {
    if (_isPopping) return;
    _isPopping = true;
    _isFinished = true;
    _autoSaveTimer?.cancel();
    FocusScope.of(context).unfocus();

    final existsInRepo = widget.repository.getAllNotes().any(
      (n) => n.id == _noteId,
    );

    final isTrash = _folder == NoteFolder.trash;
    final previousFolder = _folder;
    if (!isTrash) {
      _history.capture(() {
        _folder = NoteFolder.trash;
        _trashedAt = DateTime.now().toUtc();
      });
    }

    if (isTrash) {
      if (existsInRepo) {
        widget.repository.deleteNote(_noteId);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Note deleted forever')));
      }
    } else {
      if (!_hasContent) {
        if (existsInRepo) {
          widget.repository.deleteNote(_noteId);
        }
      } else {
        _updatedAt = _getMonotonicUpdatedAt();
        final note = Note(
          id: _noteId,
          title: _titleController.text.trim(),
          blocks: List<NoteBlock>.from(_blocks),
          createdAt: _createdAt,
          updatedAt: _updatedAt,
          folder: _folder,
          isPinned: _isPinned,
          labels: List<String>.from(_labels),
          colorValue: _colorValue,
          imageBlobId: _imageBlobId,
        );
        widget.repository.saveNote(note);
      }
      if (mounted) {
        final noteId = _noteId;
        final repository = widget.repository;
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
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _togglePin() {
    _history.capture(() {
      setState(() {
        _isPinned = !_isPinned;
      });

      _saveCurrentNote();

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isPinned ? 'Note pinned' : 'Note unpinned'),
            action: SnackBarAction(label: 'Undo', onPressed: _togglePin),
          ),
        );
      }
    });
  }

  void _saveCurrentNote() {
    _autoSaveTimer?.cancel();
    final note = _buildCurrentNote();
    if (note != null) {
      _isDirty = false;
      widget.repository.saveNote(note);
    }
  }

  Future<void> _exportNote() async {
    if (!_hasContent) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot export empty note')),
        );
      }
      return;
    }

    _saveCurrentNote();

    final title = _titleController.text.trim();
    try {
      final payload = await NoteExporter.exportNote(
        title: title,
        blocks: _blocks,
        labels: _labels,
        loadBlobBytes: widget.repository.readBlobBytes,
      );

      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      final file = payload.toXFile();

      await SharePlatform.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [payload.fileName],
          subject: title.isNotEmpty ? title : null,
          sharePositionOrigin: origin,
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to export note: $error')),
        );
      }
    }
  }

  void _showNoteOptionsModal() {
    FocusScope.of(context).unfocus();
    NoteOptionsSheet.show(
      context: context,
      isPinned: _isPinned,
      isArchived: _folder == NoteFolder.archive,
      isTrash: _folder == NoteFolder.trash,
      onTogglePin: _togglePin,
      onClone: _cloneNote,
      onExport: _exportNote,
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
            .difference(_labels.toSet())
            .toList()
          ..sort();
    NoteLabelsSheet.show(
      context: context,
      labels: _labels,
      suggestions: suggestions,
      onChanged: (labels) {
        _history.capture(() {
          setState(() {
            _labels = labels;
          });
          _saveCurrentNote();
        });
      },
    );
  }

  void _openAddModal() {
    NoteAddBottomSheet.show(
      context: context,
      onOptionSelected: _handleAddOption,
    );
  }

  void _insertBlock(NoteBlock newBlock, {String? anchorId}) {
    _history.capture(() {
      _syncTextControllersToBlocks();
      int targetIndex = _blocks.indexWhere(
        (b) => b.id == (anchorId ?? _activeBlockId),
      );
      if (targetIndex < 0) {
        targetIndex = _blocks.isEmpty ? 0 : _blocks.length - 1;
      }

      setState(() {
        if (_blocks.isNotEmpty &&
            targetIndex < _blocks.length &&
            _blocks[targetIndex].type == NoteBlockType.text) {
          final currentBlock = _blocks[targetIndex];
          final ctrl = _textControllers[currentBlock.id];
          final text = ctrl?.text ?? currentBlock.text;

          if (text.trim().isEmpty) {
            _textControllers.remove(currentBlock.id)?.dispose();
            _textFocusNodes.remove(currentBlock.id)?.dispose();
            _blocks[targetIndex] = newBlock;
          } else {
            final sel = ctrl?.selection;
            final cursorPos = (sel != null && sel.isValid && sel.isCollapsed)
                ? sel.baseOffset
                : text.length;
            final clamped = cursorPos.clamp(0, text.length);
            final before = text.substring(0, clamped);
            final after = text.substring(clamped);

            if (before.isEmpty) {
              _blocks[targetIndex] = currentBlock.copyWith(text: after);
              ctrl?.text = after;
              _blocks.insert(targetIndex, newBlock);
            } else if (after.isEmpty) {
              _blocks[targetIndex] = currentBlock.copyWith(text: before);
              ctrl?.text = before;
              _blocks.insert(targetIndex + 1, newBlock);
            } else {
              _blocks[targetIndex] = currentBlock.copyWith(text: before);
              ctrl?.text = before;
              final afterBlock = NoteBlock(
                id: const Uuid().v4(),
                type: NoteBlockType.text,
                text: after,
              );
              _blocks.insert(targetIndex + 1, newBlock);
              _blocks.insert(targetIndex + 2, afterBlock);
            }
          }
        } else {
          final insertAt = targetIndex >= 0 ? targetIndex + 1 : _blocks.length;
          _blocks.insert(insertAt, newBlock);
        }
        _activeBlockId = newBlock.id;
      });
      _scheduleAutoSave();
    });
  }

  NoteBlock _newTextBlock() =>
      NoteBlock(id: const Uuid().v4(), type: NoteBlockType.text, text: '');

  void _removeBlockAt(int index) {
    if (index < 0 || index >= _blocks.length) return;
    _history.capture(() {
      setState(() {
        final removed = _blocks.removeAt(index);
        _textControllers.remove(removed.id)?.dispose();
        _textFocusNodes.remove(removed.id)?.dispose();

        if (_blocks.isEmpty) {
          final textBlock = _newTextBlock();
          _blocks.add(textBlock);
          _activeBlockId = textBlock.id;
        } else {
          for (int i = _blocks.length - 1; i > 0; i--) {
            if (_blocks[i].type == NoteBlockType.text &&
                _blocks[i - 1].type == NoteBlockType.text &&
                (_blocks[i - 1].linkPreview == null ||
                    _blocks[i - 1].linkPreview!.isDismissed)) {
              final prev = _blocks[i - 1];
              final curr = _blocks[i];
              final mergedText = prev.text.isEmpty
                  ? curr.text
                  : (curr.text.isEmpty
                        ? prev.text
                        : '${prev.text}\n${curr.text}');
              _blocks[i - 1] = prev.copyWith(text: mergedText);
              final oldCurr = _blocks.removeAt(i);
              _textControllers.remove(oldCurr.id)?.dispose();
              _textFocusNodes.remove(oldCurr.id)?.dispose();
              final prevCtrl = _textControllers[prev.id];
              if (prevCtrl != null) {
                prevCtrl.text = mergedText;
              }
            }
          }
          final targetIndex = (index - 1).clamp(0, _blocks.length - 1);
          final targetBlock = _blocks[targetIndex];
          _activeBlockId = targetBlock.id;
          if (targetBlock.type == NoteBlockType.text) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                final targetCtrl = _getTextController(targetBlock);
                targetCtrl.selection = TextSelection.collapsed(
                  offset: targetCtrl.text.length,
                );
                _getTextFocusNode(targetBlock).requestFocus();
              }
            });
          }
        }
      });
      _scheduleAutoSave();
    });
  }

  void _mergeAdjacentTextBlocks() {
    _history.capture(() {
      _syncTextControllersToBlocks();
      bool changed = false;
      for (int i = _blocks.length - 1; i > 0; i--) {
        if (_blocks[i].type == NoteBlockType.text &&
            _blocks[i - 1].type == NoteBlockType.text &&
            (_blocks[i - 1].linkPreview == null ||
                _blocks[i - 1].linkPreview!.isDismissed)) {
          final prev = _blocks[i - 1];
          final curr = _blocks[i];
          final mergedText = prev.text.isEmpty
              ? curr.text
              : (curr.text.isEmpty ? prev.text : '${prev.text}\n${curr.text}');
          _blocks[i - 1] = prev.copyWith(text: mergedText);
          final removed = _blocks.removeAt(i);
          _textControllers.remove(removed.id)?.dispose();
          _textFocusNodes.remove(removed.id)?.dispose();
          final prevCtrl = _textControllers[prev.id];
          if (prevCtrl != null) {
            prevCtrl.text = mergedText;
          }
          changed = true;
        }
      }
      if (changed) {
        setState(() {});
      }
    });
  }

  void _handleAddOption(NoteAddOption option) {
    switch (option) {
      case NoteAddOption.checklist:
        _addChecklistItem();
        break;
      case NoteAddOption.table:
        _addTable();
        break;
      case NoteAddOption.drawing:
        _addDrawing();
        break;
      case NoteAddOption.media:
        _addMediaAttachment();
        break;
      case NoteAddOption.audio:
        _addAudioRecording();
        break;
    }
  }

  void _addChecklistItem() {
    _insertBlock(
      NoteBlock(
        id: const Uuid().v4(),
        type: NoteBlockType.checklist,
        checklist: [
          NoteChecklistItem(id: const Uuid().v4(), text: '', isChecked: false),
        ],
      ),
    );
  }

  void _addTable() {
    _insertBlock(
      NoteBlock(
        id: const Uuid().v4(),
        type: NoteBlockType.table,
        table: NoteTable(
          id: const Uuid().v4(),
          headers: ['', ''],
          rows: [
            ['', ''],
          ],
        ),
      ),
    );
  }

  void _addDrawing() {
    _insertBlock(
      NoteBlock(
        id: const Uuid().v4(),
        type: NoteBlockType.drawing,
        drawing: NoteDrawing(id: const Uuid().v4(), strokes: const []),
      ),
    );
  }

  void _addAudioRecording() {
    _insertBlock(
      NoteBlock(
        id: const Uuid().v4(),
        type: NoteBlockType.attachment,
        attachment: NoteAttachment(
          id: const Uuid().v4(),
          type: AttachmentType.audio,
          name: '',
          blobId: '',
          mimeType: 'audio/aac',
        ),
      ),
    );
  }

  Future<void> _addMediaAttachment() async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null || !mounted || _isDisposed) return;
      setState(() {
        _isImportingMedia = true;
      });
      try {
        final bytes = await file.readAsBytes();
        if (!mounted || _isDisposed) return;
        final block = await buildMediaBlock(
          name: file.name,
          bytes: bytes,
          storeBlob: widget.repository.storeBlob,
          isCancelled: () => !mounted || _isDisposed,
        );
        if (!mounted || _isDisposed) {
          final blobId = block?.attachment?.blobId;
          if (blobId != null && blobId.isNotEmpty) {
            unawaited(widget.repository.deleteBlob(blobId));
          }
          return;
        }
        if (block != null) {
          _insertBlock(block);
        }
      } finally {
        if (mounted && !_isDisposed) {
          setState(() {
            _isImportingMedia = false;
          });
        }
      }
    } catch (error) {
      if (mounted && !_isDisposed) {
        _showAttachmentError('media', error);
      }
    }
  }

  void _showAttachmentError(String kind, Object error) {
    debugPrint('Could not add $kind: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Could not add $kind: $error')));
  }

  void _showBackgroundModal() {
    NoteBackgroundBottomSheet.show(
      context: context,
      currentColorValue: _colorValue,
      currentImageBlobId: _imageBlobId,
      storeBlob: widget.repository.storeBlob,
      onColorSelected: (color) {
        _history.capture(() {
          setState(() {
            _colorValue = color;
            _isDirty = true;
          });
          _scheduleAutoSave();
        });
      },
      onImageSelected: (blobId) {
        _history.capture(() {
          setState(() {
            _imageBlobId = blobId;
            _isDirty = true;
          });
          _scheduleAutoSave();
        });
      },
      onImageRemoved: () {
        _history.capture(() {
          setState(() {
            _imageBlobId = null;
            _isDirty = true;
          });
          _scheduleAutoSave();
        });
      },
    );
  }

  void _insertTextBlockAfter(int index) {
    _history.capture(() {
      if (index < _blocks.length - 1 &&
          _blocks[index + 1].type == NoteBlockType.text) {
        final nextBlock = _blocks[index + 1];
        _activeBlockId = nextBlock.id;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            final targetCtrl = _getTextController(nextBlock);
            targetCtrl.selection = const TextSelection.collapsed(offset: 0);
            _getTextFocusNode(nextBlock).requestFocus();
            SystemChannels.textInput.invokeMethod<void>('TextInput.show');
          }
        });
        return;
      }
      final newBlock = _newTextBlock();
      setState(() {
        _blocks.insert(index + 1, newBlock);
        _activeBlockId = newBlock.id;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _getTextFocusNode(newBlock).requestFocus();
          SystemChannels.textInput.invokeMethod<void>('TextInput.show');
        }
      });
      _scheduleAutoSave();
    });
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
      blockCount: _blocks.length,
      viewportHeight: viewportHeight,
      isOnlyBlock: _blocks.length == 1 && _blocks.first.id == block.id,
      hasBackgroundImage: _imageBlobId != null,
      storeBlob: widget.repository.storeBlob,
      loadBlobBytes: widget.repository.readBlobBytes,
      textController: isText ? _getTextController(block) : null,
      textFocusNode: isText ? _getTextFocusNode(block) : null,
      contentInsertionConfiguration: isText
          ? _contentInsertionConfiguration(block)
          : null,
      backgroundColor: resolvedColor,
      searchController: _searchController,
      onBlockChanged: (updated) {
        final prev = _blocks[index];
        if (LinkPreviewService.previewsEnabled.value &&
            prev.type == NoteBlockType.text &&
            prev.linkPreview != null &&
            !prev.linkPreview!.isDismissed &&
            updated.text.endsWith('\n') &&
            !prev.text.endsWith('\n')) {
          final cleanText = updated.text.substring(0, updated.text.length - 1);
          final ctrl = _getTextController(prev);
          ctrl.value = TextEditingValue(
            text: cleanText,
            selection: TextSelection.collapsed(offset: cleanText.length),
          );
          _history.capture(() {
            setState(() {
              _blocks[index] = prev.copyWith(text: cleanText);
            });
          });
          _insertTextBlockAfter(index);
          return;
        }

        final isSimpleTextUpdate =
            prev.type == NoteBlockType.text &&
            updated.type == NoteBlockType.text &&
            prev.linkPreview == updated.linkPreview;

        _history.capture(() {
          if (isSimpleTextUpdate) {
            _blocks[index] = updated;
          } else {
            setState(() {
              _blocks[index] = updated;
            });
          }
          _scheduleAutoSave();
        });
        if (updated.type == NoteBlockType.text && updated.text != prev.text) {
          _checkLinkPreview(updated.id, updated.text);
        }
      },
      onBlockDeleted: _removeBlockAt,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolvedColor = NoteColorPresets.resolveColor(
      _colorValue,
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
        appBar: AppBar(
          backgroundColor: resolvedColor ?? theme.colorScheme.surface,
          bottom: _isImportingMedia
              ? const PreferredSize(
                  preferredSize: Size.fromHeight(SensusSpacing.xs),
                  child: LinearProgressIndicator(),
                )
              : null,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back',
            onPressed: _handleBack,
          ),
          actions: [
            if (widget.repository is EncryptedNotesRepository)
              SyncIndicatorButton(
                syncService:
                    (widget.repository as EncryptedNotesRepository).syncService,
                onPreSync: _flushCurrentState,
              ),
            IconButton(
              icon: const Icon(Icons.label_outline_rounded),
              tooltip: 'Edit labels',
              onPressed: _showLabelsModal,
            ),
            IconButton(
              icon: const Icon(Icons.info_outline_rounded),
              tooltip: 'Note details',
              onPressed: _showNoteInfo,
            ),
            IconButton(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: 'More options',
              onPressed: _showNoteOptionsModal,
            ),
          ],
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
                              if (_imageBlobId != null &&
                                  _imageBlobId!.trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: SensusSpacing.lg,
                                  ),
                                  child: EditorContentWidth(
                                    child: Card(
                                      clipBehavior: Clip.antiAlias,
                                      child: NoteImageAttachment(
                                        blobId: _imageBlobId!,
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
                                controller: _titleController,
                                onChanged: (_) => _scheduleAutoSave(),
                                maxLines: 1,
                                textInputAction: TextInputAction.next,
                                style: theme.textTheme.headlineMedium,
                                decoration: const InputDecoration.collapsed(
                                  hintText: 'Title',
                                ),
                                contentInsertionConfiguration:
                                    ContentInsertionConfiguration(
                                      onContentInserted:
                                          _insertKeyboardContentAfterTitle,
                                    ),
                              ),
                              const SizedBox(height: SensusSpacing.md),
                            ],
                          ),
                          footer: GestureDetector(
                            key: const ValueKey('editor_footer'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (_blocks.isNotEmpty &&
                                  _blocks.last.type == NoteBlockType.text &&
                                  (!LinkPreviewService.previewsEnabled.value ||
                                      _blocks.last.linkPreview == null ||
                                      _blocks.last.linkPreview!.isDismissed)) {
                                final ctrl = _textControllers[_blocks.last.id];
                                if (ctrl != null) {
                                  ctrl.selection = TextSelection.collapsed(
                                    offset: ctrl.text.length,
                                  );
                                }
                                _getTextFocusNode(_blocks.last).requestFocus();
                                SystemChannels.textInput.invokeMethod<void>(
                                  'TextInput.show',
                                );
                              } else {
                                final textBlock = _newTextBlock();
                                setState(() {
                                  _blocks.add(textBlock);
                                  _activeBlockId = textBlock.id;
                                });
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (mounted) {
                                    _getTextFocusNode(textBlock).requestFocus();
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
                          itemCount: _blocks.length,
                          proxyDecorator: (child, index, animation) {
                            return Material(
                              color: resolvedColor ?? theme.colorScheme.surface,
                              child: child,
                            );
                          },
                          onReorderItem: (oldIndex, newIndex) {
                            setState(() {
                              final item = _blocks.removeAt(oldIndex);
                              _blocks.insert(newIndex, item);
                            });
                            _mergeAdjacentTextBlocks();
                          },
                          itemBuilder: (context, index) {
                            final block = _blocks[index];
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
                      history: _history,
                      contentFocusNode: _activeTextFocusNode,
                      onUndo: _undo,
                      onRedo: _redo,
                    ),
                    const SizedBox(height: SensusSpacing.sm),
                    EditorFormatBar(
                      controller: _activeTextController,
                      contentFocusNode: _activeTextFocusNode,
                      mode: _barMode,
                      searchController: _searchController,
                      onSearchQueryChanged: _handleSearchQueryChanged,
                      backgroundColor: resolvedColor,
                      onModeChanged: (mode) {
                        setState(() {
                          _barMode = mode;
                        });
                        if (mode != EditorBarMode.search) {
                          _searchController.clearSearch();
                          _syncSearchToControllers();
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
