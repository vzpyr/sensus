import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../platform/clipboard/clipboard_paste_platform.dart';
import '../repositories/notes_repository.dart';
import '../services/clipboard_paste_service.dart';
import '../services/link_preview_service.dart';
import '../utils/attachment_builder.dart';
import '../utils/note_exporter.dart';
import '../utils/search_highlight_helper.dart';
import '../widgets/widgets.dart';
import 'note_editor_history.dart';
import 'note_search_controller.dart';
import 'rich_markdown_editing_controller.dart';

class NoteEditorController extends ChangeNotifier {
  final NotesRepository repository;
  final Note? initialNote;
  final ClipboardPasteService clipboardPasteService;
  final LinkPreviewService linkPreviewService;

  late String _noteId;
  late DateTime _createdAt;
  late DateTime _updatedAt;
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
  bool _isImportingMedia = false;
  bool _isDisposed = false;

  late final SearchHighlightEditingController _titleController;
  late final NoteSearchController _searchController;
  late final NoteEditorHistory _history;

  final Map<String, RichMarkdownEditingController> _textControllers = {};
  final Map<String, FocusNode> _textFocusNodes = {};
  final Map<String, Timer> _linkPreviewTimers = {};
  Timer? _autoSaveTimer;

  RichMarkdownEditingController? _fallbackController;
  FocusNode? _fallbackFocusNode;

  void Function(String message)? onShowMessage;
  void Function(String kind, Object error)? onAttachmentError;
  VoidCallback? onRemoteDelete;

  NoteEditorController({
    required this.repository,
    this.initialNote,
    NoteAddOption? initialAddOption,
    ClipboardPasteService? clipboardPasteService,
    LinkPreviewService? linkPreviewService,
  }) : clipboardPasteService =
           clipboardPasteService ?? const ClipboardPasteService(),
       linkPreviewService = linkPreviewService ?? LinkPreviewService() {
    _init(initialAddOption);
  }

  String get noteId => _noteId;
  DateTime get createdAt => _createdAt;
  DateTime get updatedAt => _updatedAt;
  NoteFolder get folder => _folder;
  DateTime? get trashedAt => _trashedAt;
  bool get isPinned => _isPinned;
  List<String> get labels => List.unmodifiable(_labels);
  int? get colorValue => _colorValue;
  String? get imageBlobId => _imageBlobId;
  List<NoteBlock> get blocks => List.unmodifiable(_blocks);
  String? get activeBlockId => _activeBlockId;
  bool get isDirty => _isDirty;
  bool get isFinished => _isFinished;
  bool get isImportingMedia => _isImportingMedia;

  SearchHighlightEditingController get titleController => _titleController;
  NoteSearchController get searchController => _searchController;
  NoteEditorHistory get history => _history;

  void _init(NoteAddOption? initialAddOption) {
    _noteId = initialNote?.id ?? const Uuid().v4();
    _createdAt = initialNote?.createdAt.toUtc() ?? DateTime.now().toUtc();
    _updatedAt = initialNote?.updatedAt.toUtc() ?? _createdAt;
    _folder = initialNote?.folder ?? NoteFolder.notes;
    _trashedAt = initialNote?.trashedAt;
    _isPinned = initialNote?.isPinned ?? false;
    _labels = List<String>.from(initialNote?.labels ?? const []);
    _colorValue = initialNote?.colorValue;
    _imageBlobId = initialNote?.imageBlobId;

    if (initialNote != null && initialNote!.blocks.isNotEmpty) {
      _blocks = List<NoteBlock>.from(initialNote!.blocks);
    } else {
      _blocks = [
        NoteBlock(
          id: const Uuid().v4(),
          type: NoteBlockType.text,
          text: initialNote?.content ?? '',
        ),
      ];
    }
    _activeBlockId = _blocks.first.id;

    _titleController = SearchHighlightEditingController(
      text: initialNote?.title ?? '',
    );
    _searchController = NoteSearchController();
    _searchController.addListener(_onSearchStateChanged);

    if (repository is ChangeNotifier) {
      (repository as ChangeNotifier).addListener(_onRepositoryUpdated);
    }

    addClipboardPasteListener(_nativePasteHandler);
    LinkPreviewService.previewsEnabled.addListener(_onPreviewsEnabledChanged);

    if (LinkPreviewService.previewsEnabled.value) {
      for (final block in _blocks) {
        if (block.type == NoteBlockType.text &&
            block.linkPreview == null &&
            block.text.trim().isNotEmpty) {
          checkLinkPreview(block.id, block.text);
        }
      }
    }

    _history = NoteEditorHistory(
      repository: repository,
      onCapture: pushHistorySnapshot,
    );
    pushHistorySnapshot();

    if (initialAddOption != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) {
          handleAddOption(initialAddOption);
        }
      });
    }
  }

  void setActiveBlockId(String id) {
    if (_activeBlockId != id) {
      _activeBlockId = id;
      notifyListeners();
    }
  }

  RichMarkdownEditingController getTextController(NoteBlock block) {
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

  FocusNode getTextFocusNode(NoteBlock block) {
    var node = _textFocusNodes[block.id];
    if (node == null) {
      node = FocusNode();
      node.onKeyEvent = (focusNode, event) {
        if (event is KeyDownEvent) {
          if (_isPasteShortcut(event)) {
            handlePasteShortcut(block);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.backspace) {
            final idx = _blocks.indexWhere((b) => b.id == block.id);
            if (idx > 0 && _blocks.length > 1) {
              final ctrl = getTextController(block);
              if (ctrl.text.isEmpty &&
                  ctrl.selection.isCollapsed &&
                  ctrl.selection.baseOffset == 0) {
                removeBlockAt(idx);
                return KeyEventResult.handled;
              }
            }
          }
        }
        return KeyEventResult.ignored;
      };
      node.addListener(() {
        if (node!.hasFocus) {
          setActiveBlockId(block.id);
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

  Future<void> handlePasteShortcut(NoteBlock block) async {
    final result = await clipboardPasteService.read();
    if (_isDisposed) return;

    switch (result) {
      case ClipboardPasteAttachments(:final attachments):
        await insertAttachments(attachments, anchorId: block.id);
      case ClipboardPasteText(:final text):
        pasteTextIntoBlock(block, text);
      case ClipboardPasteEmpty():
        break;
    }
  }

  Future<void> insertAttachments(
    List<PastedAttachment> attachments, {
    String? anchorId,
  }) async {
    var anchor = anchorId;
    try {
      for (final pasted in attachments) {
        if (_isDisposed) return;
        final block = await buildMediaBlock(
          name: pasted.name,
          bytes: pasted.bytes,
          mimeType: pasted.mimeType,
          storeBlob: repository.storeBlob,
          isCancelled: () => _isDisposed,
        );
        if (_isDisposed) {
          final blobId = block?.attachment?.blobId;
          if (blobId != null && blobId.isNotEmpty) {
            unawaited(repository.deleteBlob(blobId));
          }
          return;
        }
        if (block != null) {
          insertBlock(block, anchorId: anchor);
          anchor = block.id;
        }
      }
    } catch (error) {
      if (!_isDisposed) {
        onAttachmentError?.call('attachment', error);
      }
    }
  }

  Future<void> handleKeyboardContentInserted(
    NoteBlock block,
    KeyboardInsertedContent content,
  ) async {
    if (!content.hasData) return;
    final prepared = await PastedAttachment.fromKeyboardContent(content)
        .preparedForStorage();
    if (_isDisposed) return;
    await insertAttachments([prepared], anchorId: block.id);
  }

  ContentInsertionConfiguration contentInsertionConfiguration(NoteBlock block) {
    return ContentInsertionConfiguration(
      onContentInserted: (content) =>
          handleKeyboardContentInserted(block, content),
    );
  }

  Future<void> insertKeyboardContentAfterTitle(
    KeyboardInsertedContent content,
  ) async {
    if (!content.hasData) return;
    final prepared = await PastedAttachment.fromKeyboardContent(content)
        .preparedForStorage();
    if (_isDisposed) return;
    final firstText = _blocks
        .where((b) => b.type == NoteBlockType.text)
        .firstOrNull;
    await insertAttachments([prepared], anchorId: firstText?.id);
  }

  void pasteTextIntoBlock(NoteBlock block, String text) {
    final index = _blocks.indexWhere((b) => b.id == block.id);
    if (index < 0) return;
    final controller = getTextController(block);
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
    checkLinkPreview(block.id, updated, immediate: true);
    notifyListeners();
  }

  void checkLinkPreview(String blockId, String text, {bool immediate = false}) {
    if (!LinkPreviewService.previewsEnabled.value) return;
    final url = linkPreviewService.extractFirstUrl(text);
    final index = _blocks.indexWhere((b) => b.id == blockId);
    if (index < 0) return;
    final currentBlock = _blocks[index];

    if (url == null) {
      _linkPreviewTimers.remove(blockId)?.cancel();
      if (currentBlock.linkPreview != null) {
        _blocks[index] = currentBlock.copyWith(clearLinkPreview: true);
        scheduleAutoSave();
        notifyListeners();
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
    final preview = await linkPreviewService.fetchMetadata(url);
    if (_isDisposed) return;
    final index = _blocks.indexWhere((b) => b.id == blockId);
    if (index < 0) return;
    final currentBlock = _blocks[index];
    if (linkPreviewService.extractFirstUrl(currentBlock.text) != url) return;

    _blocks[index] = preview != null
        ? currentBlock.copyWith(linkPreview: preview)
        : currentBlock.copyWith(clearLinkPreview: true);
    scheduleAutoSave();
    notifyListeners();
  }

  RichMarkdownEditingController get activeTextController {
    final textBlocks = _blocks.where((b) => b.type == NoteBlockType.text);
    if (textBlocks.isNotEmpty) {
      final active = textBlocks.firstWhere(
        (b) => b.id == _activeBlockId,
        orElse: () => textBlocks.first,
      );
      return getTextController(active);
    }
    _fallbackController ??= RichMarkdownEditingController();
    return _fallbackController!;
  }

  FocusNode get activeTextFocusNode {
    final textBlocks = _blocks.where((b) => b.type == NoteBlockType.text);
    if (textBlocks.isNotEmpty) {
      final active = textBlocks.firstWhere(
        (b) => b.id == _activeBlockId,
        orElse: () => textBlocks.first,
      );
      return getTextFocusNode(active);
    }
    _fallbackFocusNode ??= FocusNode();
    return _fallbackFocusNode!;
  }

  void syncTextControllersToBlocks() {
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
    if (_isDisposed) return;
    pasteIntoActiveBlock();
  }

  Future<void> pasteIntoActiveBlock() async {
    final block = _blocks.firstWhere(
      (b) => b.id == _activeBlockId && b.type == NoteBlockType.text,
      orElse: () => _blocks.firstWhere(
        (b) => b.type == NoteBlockType.text,
        orElse: () => _blocks.first,
      ),
    );
    await handlePasteShortcut(block);
  }

  void _onPreviewsEnabledChanged() {
    notifyListeners();
  }

  DateTime _getMonotonicUpdatedAt() {
    final now = DateTime.now().toUtc();
    return (_updatedAt.isAfter(now) || _updatedAt.isAtSameMomentAs(now))
        ? _updatedAt.add(const Duration(milliseconds: 1))
        : now;
  }

  bool get hasContent {
    syncTextControllersToBlocks();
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

  Note? buildCurrentNote() {
    if (!hasContent) {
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

  Future<void> flushCurrentState() async {
    if (_isFinished || !_isDirty) return;
    _autoSaveTimer?.cancel();
    final note = buildCurrentNote();
    if (note != null) {
      _isDirty = false;
      await repository.saveNote(note);
    }
  }

  void _onSearchStateChanged() {
    if (_isDisposed) return;
    _syncSearchToControllers();
    notifyListeners();
  }

  void handleSearchQueryChanged(String query) {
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

  void scheduleAutoSave() {
    if (_isFinished) return;
    _isDirty = true;
    if (_searchController.searchQuery.trim().isNotEmpty) {
      syncTextControllersToBlocks();
      _searchController.updateDocument(
        title: _titleController.text,
        blocks: _blocks,
      );
      _syncSearchToControllers();
    }
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 500), () {
      if (!_isFinished && !_isDisposed) {
        unawaited(flushCurrentState());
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

  void pushHistorySnapshot() {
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

  void restoreFromSnapshot(NoteEditorSnapshot snapshot) {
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
    notifyListeners();
  }

  void undo() {
    final snapshot = _history.undo();
    if (snapshot != null) {
      restoreFromSnapshot(snapshot);
    }
  }

  void redo() {
    final snapshot = _history.redo();
    if (snapshot != null) {
      restoreFromSnapshot(snapshot);
    }
  }

  void _onRepositoryUpdated() {
    if (_isDisposed || _isFinished) return;
    final remoteNote = repository
        .getAllNotes()
        .where((n) => n.id == _noteId)
        .firstOrNull;
    if (remoteNote == null) {
      if (initialNote != null) {
        _isFinished = true;
        onRemoteDelete?.call();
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
        notifyListeners();
      }
    } else {
      final currentBlockIds = _blocks.map((b) => b.id).toSet();
      final newRemoteBlocks = remoteNote.blocks
          .where((rb) => !currentBlockIds.contains(rb.id))
          .toList();
      if (newRemoteBlocks.isNotEmpty) {
        _blocks.addAll(newRemoteBlocks);
        notifyListeners();
      }
    }
  }

  Note? commitNote() {
    if (_isFinished) return null;
    _isFinished = true;
    _autoSaveTimer?.cancel();

    final existsInRepo = repository.getAllNotes().any((n) => n.id == _noteId);

    final note = buildCurrentNote();
    if (note == null) {
      if (existsInRepo) {
        repository.deleteNote(_noteId);
      }
      return null;
    }

    if (!_isDirty && existsInRepo) {
      return repository
              .getAllNotes()
              .where((n) => n.id == _noteId)
              .firstOrNull ??
          note;
    }

    repository.saveNote(note);
    return note;
  }

  void cloneNote() {
    if (!hasContent) return;
    saveCurrentNote();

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
    repository.saveNote(clonedNote);
    onShowMessage?.call('Note cloned');
  }

  void archiveNote({required VoidCallback onDone}) {
    _isFinished = true;
    _autoSaveTimer?.cancel();

    final existsInRepo = repository.getAllNotes().any((n) => n.id == _noteId);
    final isArchived = _folder == NoteFolder.archive;
    _history.capture(() {
      _folder = isArchived ? NoteFolder.notes : NoteFolder.archive;
    });

    if (!hasContent) {
      if (existsInRepo) {
        repository.deleteNote(_noteId);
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
      repository.saveNote(note);
    }
    onDone();
  }

  void deleteNote({required VoidCallback onDone}) {
    _isFinished = true;
    _autoSaveTimer?.cancel();

    final existsInRepo = repository.getAllNotes().any((n) => n.id == _noteId);
    final isTrash = _folder == NoteFolder.trash;
    if (!isTrash) {
      _history.capture(() {
        _folder = NoteFolder.trash;
        _trashedAt = DateTime.now().toUtc();
      });
    }

    if (isTrash) {
      if (existsInRepo) {
        repository.deleteNote(_noteId);
      }
      onShowMessage?.call('Note deleted forever');
    } else {
      if (!hasContent) {
        if (existsInRepo) {
          repository.deleteNote(_noteId);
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
        repository.saveNote(note);
      }
    }
    onDone();
  }

  void togglePin() {
    _history.capture(() {
      _isPinned = !_isPinned;
      saveCurrentNote();
      notifyListeners();
    });
  }

  void setColorValue(int? color) {
    _history.capture(() {
      _colorValue = color;
      _isDirty = true;
      scheduleAutoSave();
      notifyListeners();
    });
  }

  void setImageBlobId(String? blobId) {
    _history.capture(() {
      _imageBlobId = blobId;
      _isDirty = true;
      scheduleAutoSave();
      notifyListeners();
    });
  }

  void setLabels(List<String> labels) {
    _history.capture(() {
      _labels = labels;
      saveCurrentNote();
      notifyListeners();
    });
  }

  void saveCurrentNote() {
    _autoSaveTimer?.cancel();
    final note = buildCurrentNote();
    if (note != null) {
      _isDirty = false;
      repository.saveNote(note);
    }
  }

  Future<void> exportNote(BuildContext context) async {
    if (!hasContent) {
      onShowMessage?.call('Cannot export empty note');
      return;
    }

    saveCurrentNote();

    final title = _titleController.text.trim();
    try {
      final payload = await NoteExporter.exportNote(
        title: title,
        blocks: _blocks,
        labels: _labels,
        loadBlobBytes: repository.readBlobBytes,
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
      onShowMessage?.call('Failed to export note: $error');
    }
  }

  void insertBlock(NoteBlock newBlock, {String? anchorId}) {
    _history.capture(() {
      syncTextControllersToBlocks();
      int targetIndex = _blocks.indexWhere(
        (b) => b.id == (anchorId ?? _activeBlockId),
      );
      if (targetIndex < 0) {
        targetIndex = _blocks.isEmpty ? 0 : _blocks.length - 1;
      }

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
      scheduleAutoSave();
      notifyListeners();
    });
  }

  NoteBlock _newTextBlock() =>
      NoteBlock(id: const Uuid().v4(), type: NoteBlockType.text, text: '');

  void removeBlockAt(int index) {
    if (index < 0 || index >= _blocks.length) return;
    _history.capture(() {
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
      }
      scheduleAutoSave();
      notifyListeners();
    });
  }

  void mergeAdjacentTextBlocks() {
    _history.capture(() {
      syncTextControllersToBlocks();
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
        notifyListeners();
      }
    });
  }

  void handleAddOption(NoteAddOption option) {
    switch (option) {
      case NoteAddOption.checklist:
        addChecklistItem();
        break;
      case NoteAddOption.table:
        addTable();
        break;
      case NoteAddOption.drawing:
        addDrawing();
        break;
      case NoteAddOption.media:
        addMediaAttachment();
        break;
      case NoteAddOption.audio:
        addAudioRecording();
        break;
    }
  }

  void addChecklistItem() {
    insertBlock(
      NoteBlock(
        id: const Uuid().v4(),
        type: NoteBlockType.checklist,
        checklist: [
          NoteChecklistItem(id: const Uuid().v4(), text: '', isChecked: false),
        ],
      ),
    );
  }

  void addTable() {
    insertBlock(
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

  void addDrawing() {
    insertBlock(
      NoteBlock(
        id: const Uuid().v4(),
        type: NoteBlockType.drawing,
        drawing: NoteDrawing(id: const Uuid().v4(), strokes: const []),
      ),
    );
  }

  void addAudioRecording() {
    insertBlock(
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

  Future<void> addMediaAttachment() async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null || _isDisposed) return;
      _isImportingMedia = true;
      notifyListeners();
      try {
        final bytes = await file.readAsBytes();
        if (_isDisposed) return;
        final block = await buildMediaBlock(
          name: file.name,
          bytes: bytes,
          storeBlob: repository.storeBlob,
          isCancelled: () => _isDisposed,
        );
        if (_isDisposed) {
          final blobId = block?.attachment?.blobId;
          if (blobId != null && blobId.isNotEmpty) {
            unawaited(repository.deleteBlob(blobId));
          }
          return;
        }
        if (block != null) {
          insertBlock(block);
        }
      } finally {
        if (!_isDisposed) {
          _isImportingMedia = false;
          notifyListeners();
        }
      }
    } catch (error) {
      if (!_isDisposed) {
        onAttachmentError?.call('media', error);
      }
    }
  }

  void insertTextBlockAfter(int index, {VoidCallback? onFocused}) {
    _history.capture(() {
      if (index < _blocks.length - 1 &&
          _blocks[index + 1].type == NoteBlockType.text) {
        final nextBlock = _blocks[index + 1];
        _activeBlockId = nextBlock.id;
        onFocused?.call();
        notifyListeners();
        return;
      }
      final newBlock = _newTextBlock();
      _blocks.insert(index + 1, newBlock);
      _activeBlockId = newBlock.id;
      scheduleAutoSave();
      onFocused?.call();
      notifyListeners();
    });
  }

  void updateBlock(int index, NoteBlock updated) {
    final prev = _blocks[index];
    final isSimpleTextUpdate =
        prev.type == NoteBlockType.text &&
        updated.type == NoteBlockType.text &&
        prev.linkPreview == updated.linkPreview;

    _history.capture(() {
      _blocks[index] = updated;
      scheduleAutoSave();
      if (!isSimpleTextUpdate) {
        notifyListeners();
      }
    });

    if (updated.type == NoteBlockType.text && updated.text != prev.text) {
      checkLinkPreview(updated.id, updated.text);
    }
  }

  void reorderBlocks(int oldIndex, int newIndex) {
    _history.capture(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final item = _blocks.removeAt(oldIndex);
      _blocks.insert(newIndex, item);
      scheduleAutoSave();
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (repository is ChangeNotifier) {
      (repository as ChangeNotifier).removeListener(_onRepositoryUpdated);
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
    commitNote();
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
}
