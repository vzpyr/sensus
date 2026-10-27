import 'dart:convert';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:uuid/uuid.dart';

import '../controllers/rich_markdown_editing_controller.dart';
import '../models/format_state.dart';
import '../models/note.dart';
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
import '../theme/sensus_shapes.dart';
import '../utils/attachment_builder.dart';
import '../utils/clipboard_paste_platform.dart';
import '../utils/export_filename_formatter.dart';
import '../utils/image_utils.dart';
import '../widgets/editor_content_width.dart';
import '../widgets/editor_format_bar.dart';
import '../widgets/note_add_bottom_sheet.dart';
import '../widgets/note_background_bottom_sheet.dart';
import '../widgets/note_block_tile.dart';
import '../widgets/note_card.dart';
import '../widgets/note_image_attachment.dart';
import '../widgets/note_labels_sheet.dart';
import '../widgets/note_options_sheet.dart';

class NoteEditorScreen extends StatefulWidget {
  final Note? initialNote;
  final NotesRepository repository;
  final NoteAddOption? initialAddOption;
  final ClipboardPasteService? clipboardPasteService;

  const NoteEditorScreen({
    super.key,
    this.initialNote,
    required this.repository,
    this.initialAddOption,
    this.clipboardPasteService,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  final Map<String, RichMarkdownEditingController> _textControllers = {};
  final Map<String, FocusNode> _textFocusNodes = {};
  RichMarkdownEditingController? _fallbackController;
  FocusNode? _fallbackFocusNode;
  late final String _noteId;
  late final DateTime _createdAt;
  late final DateTime _updatedAt;
  late final ClipboardPasteService _clipboardPasteService;
  late NoteFolder _folder;
  late bool _isPinned;
  late List<String> _labels;
  int? _colorValue;
  String? _imageUrl;
  late List<NoteBlock> _blocks;
  String? _activeBlockId;
  bool _isFinished = false;
  bool _isPopping = false;
  EditorBarMode _barMode = EditorBarMode.collapsed;

  @override
  void initState() {
    super.initState();
    _noteId = widget.initialNote?.id ?? const Uuid().v4();
    _createdAt = widget.initialNote?.createdAt ?? DateTime.now().toUtc();
    _updatedAt = widget.initialNote?.updatedAt ?? _createdAt;
    _clipboardPasteService =
        widget.clipboardPasteService ?? ClipboardPasteService();
    _folder = widget.initialNote?.folder ?? NoteFolder.notes;
    _isPinned = widget.initialNote?.isPinned ?? false;
    _labels = List<String>.from(widget.initialNote?.labels ?? const []);
    _colorValue = widget.initialNote?.colorValue;
    _imageUrl = widget.initialNote?.imageUrl;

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

    _titleController = TextEditingController(
      text: widget.initialNote?.title ?? '',
    );

    addClipboardPasteListener(_nativePasteHandler);

    if (widget.initialAddOption != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _handleAddOption(widget.initialAddOption!);
        }
      });
    }
  }

  RichMarkdownEditingController _getTextController(NoteBlock block) {
    var controller = _textControllers[block.id];
    if (controller == null) {
      controller = RichMarkdownEditingController(markdown: block.text);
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
        _insertAttachments(attachments, anchorId: block.id);
      case ClipboardPasteText(:final text):
        _pasteTextIntoBlock(block, text);
      case ClipboardPasteEmpty():
        break;
    }
  }

  void _insertAttachments(
    List<PastedAttachment> attachments, {
    String? anchorId,
  }) {
    var anchor = anchorId;
    for (final pasted in attachments) {
      final block = pasted.isImage
          ? buildImageBlock(
              name: pasted.name,
              bytes: pasted.bytes,
              mimeType: pasted.mimeType,
            )
          : buildFileBlock(name: pasted.name, bytes: pasted.bytes);
      _insertBlock(block, anchorId: anchor);
      anchor = block.id;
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
    _insertAttachments([prepared], anchorId: block.id);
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
    _insertAttachments([prepared], anchorId: firstText?.id);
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
    removeClipboardPasteListener(_nativePasteHandler);
    _commitNote();
    _titleController.dispose();
    _fallbackController?.dispose();
    _fallbackFocusNode?.dispose();
    for (final ctrl in _textControllers.values) {
      ctrl.dispose();
    }
    for (final node in _textFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  Note? _commitNote() {
    if (_isFinished) return null;
    _isFinished = true;
    _syncTextControllersToBlocks();

    final title = _titleController.text.trim();
    final hasContent =
        title.isNotEmpty ||
        _blocks.any((b) {
          if (b.type == NoteBlockType.text) return b.text.trim().isNotEmpty;
          if (b.type == NoteBlockType.checklist) return b.checklist.isNotEmpty;
          if (b.type == NoteBlockType.table) return b.table != null;
          if (b.type == NoteBlockType.drawing) return b.drawing != null;
          if (b.type == NoteBlockType.attachment) return b.attachment != null;
          return false;
        }) ||
        (_imageUrl != null && _imageUrl!.isNotEmpty);

    if (!hasContent) {
      if (widget.initialNote != null) {
        widget.repository.deleteNote(_noteId);
      }
      return null;
    }

    final note = Note(
      id: _noteId,
      title: title,
      blocks: List<NoteBlock>.from(_blocks),
      createdAt: _createdAt,
      updatedAt: DateTime.now().toUtc(),
      folder: _folder,
      isPinned: _isPinned,
      labels: List<String>.from(_labels),
      colorValue: _colorValue,
      imageUrl: _imageUrl,
    );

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
        final cardColor =
            noteColor ??
            (theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow);
        Navigator.of(context).pop(
          DualOriginPopConfig(
            endRect: endRect,
            endColor: cardColor,
            endShape: theme.cardTheme.shape,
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

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[local.month - 1];
    final day = local.day;
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$month $day, $year, $hour:$minute';
  }

  void _showNoteInfoDialog() {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.info_outline_rounded),
          title: const Text('Note details'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Created', style: theme.textTheme.labelMedium),
              const SizedBox(height: 4),
              Text(
                _formatDateTime(_createdAt),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Text('Updated', style: theme.textTheme.labelMedium),
              const SizedBox(height: 4),
              Text(
                _formatDateTime(_updatedAt),
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _cloneNote() {
    _syncTextControllersToBlocks();
    final title = _titleController.text.trim();
    if (title.isEmpty && _blocks.isEmpty) return;

    final note = Note(
      id: _noteId,
      title: title,
      blocks: List<NoteBlock>.from(_blocks),
      createdAt: _createdAt,
      updatedAt: DateTime.now().toUtc(),
      folder: _folder,
      isPinned: _isPinned,
      labels: List<String>.from(_labels),
      colorValue: _colorValue,
      imageUrl: _imageUrl,
    );
    widget.repository.saveNote(note);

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
      imageUrl: _imageUrl,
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
    FocusScope.of(context).unfocus();
    _syncTextControllersToBlocks();

    final isArchived = _folder == NoteFolder.archive;
    _folder = isArchived ? NoteFolder.notes : NoteFolder.archive;

    final title = _titleController.text.trim();
    final hasContent =
        title.isNotEmpty ||
        _blocks.any((b) => b.text.trim().isNotEmpty) ||
        (_imageUrl != null && _imageUrl!.isNotEmpty);

    if (!hasContent) {
      if (widget.initialNote != null) {
        widget.repository.deleteNote(_noteId);
      }
    } else {
      final note = Note(
        id: _noteId,
        title: title,
        blocks: List<NoteBlock>.from(_blocks),
        createdAt: _createdAt,
        updatedAt: DateTime.now().toUtc(),
        folder: _folder,
        isPinned: _isPinned,
        labels: List<String>.from(_labels),
        colorValue: _colorValue,
        imageUrl: _imageUrl,
      );
      widget.repository.saveNote(note);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isArchived ? 'Note unarchived' : 'Note archived'),
        ),
      );
      Navigator.of(context).pop();
    }
  }

  void _deleteNote() {
    if (_isPopping) return;
    _isPopping = true;
    _isFinished = true;
    FocusScope.of(context).unfocus();
    _syncTextControllersToBlocks();

    final isTrash = _folder == NoteFolder.trash;
    if (isTrash) {
      widget.repository.deleteNote(_noteId);
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Note deleted forever')));
      }
    } else {
      final title = _titleController.text.trim();
      final hasContent =
          title.isNotEmpty ||
          _blocks.any((b) => b.text.trim().isNotEmpty) ||
          (_imageUrl != null && _imageUrl!.isNotEmpty);

      if (!hasContent) {
        if (widget.initialNote != null) {
          widget.repository.deleteNote(_noteId);
        }
      } else {
        final note = Note(
          id: _noteId,
          title: title,
          blocks: List<NoteBlock>.from(_blocks),
          createdAt: _createdAt,
          updatedAt: DateTime.now().toUtc(),
          folder: NoteFolder.trash,
          isPinned: _isPinned,
          labels: List<String>.from(_labels),
          colorValue: _colorValue,
          imageUrl: _imageUrl,
        );
        widget.repository.saveNote(note);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Note moved to trash')));
      }
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _togglePin() {
    setState(() {
      _isPinned = !_isPinned;
    });

    _saveCurrentNote();

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isPinned ? 'Note pinned' : 'Note unpinned')),
      );
    }
  }

  void _saveCurrentNote() {
    _syncTextControllersToBlocks();
    final title = _titleController.text.trim();
    if (title.isEmpty && _blocks.isEmpty) return;

    final note = Note(
      id: _noteId,
      title: title,
      blocks: List<NoteBlock>.from(_blocks),
      createdAt: _createdAt,
      updatedAt: DateTime.now().toUtc(),
      folder: _folder,
      isPinned: _isPinned,
      labels: List<String>.from(_labels),
    );
    widget.repository.saveNote(note);
  }

  Future<void> _exportNote() async {
    _syncTextControllersToBlocks();
    final title = _titleController.text.trim();
    final content = _blocks
        .where((b) => b.type == NoteBlockType.text && b.text.isNotEmpty)
        .map((b) => b.text)
        .join('\n\n');

    if (title.isEmpty && content.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot export empty note')),
        );
      }
      return;
    }

    _saveCurrentNote();

    final markdown = title.isNotEmpty
        ? (content.isNotEmpty ? '# $title\n\n$content\n' : '# $title\n')
        : '$content\n';

    final fileName = ExportFilenameFormatter.formatNoteFilename(title);

    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    final bytes = Uint8List.fromList(utf8.encode(markdown));
    final file = XFile.fromData(
      bytes,
      mimeType: 'text/markdown',
      name: fileName,
    );

    try {
      await SharePlatform.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [fileName],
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
        setState(() {
          _labels = labels;
        });
        _saveCurrentNote();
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
  }

  NoteBlock _newTextBlock() =>
      NoteBlock(id: const Uuid().v4(), type: NoteBlockType.text, text: '');

  void _insertEmptyLineAt(int index) {
    final textBlock = _newTextBlock();
    setState(() {
      _blocks.insert(index.clamp(0, _blocks.length), textBlock);
      _activeBlockId = textBlock.id;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _getTextFocusNode(textBlock).requestFocus();
    });
  }

  void _insertLineAbove(int index) => _insertEmptyLineAt(index);

  void _insertLineBelow(int index) => _insertEmptyLineAt(index + 1);

  void _removeBlockAt(int index) {
    if (index < 0 || index >= _blocks.length) return;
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
              _blocks[i - 1].type == NoteBlockType.text) {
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
  }

  void _mergeAdjacentTextBlocks() {
    _syncTextControllersToBlocks();
    bool changed = false;
    for (int i = _blocks.length - 1; i > 0; i--) {
      if (_blocks[i].type == NoteBlockType.text &&
          _blocks[i - 1].type == NoteBlockType.text) {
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
      case NoteAddOption.audio:
        _addAudioRecording();
        break;
      case NoteAddOption.image:
        _addImageAttachment();
        break;
      case NoteAddOption.file:
        _addFileAttachment();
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
    final audioCount = _blocks
        .where(
          (b) =>
              b.type == NoteBlockType.attachment &&
              b.attachment?.type == AttachmentType.audio,
        )
        .length;
    _insertBlock(
      NoteBlock(
        id: const Uuid().v4(),
        type: NoteBlockType.attachment,
        attachment: NoteAttachment(
          id: const Uuid().v4(),
          type: AttachmentType.audio,
          name: 'Recording ${audioCount + 1}',
          data: '',
        ),
      ),
    );
  }

  Future<void> _addImageAttachment() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final bytes = await prepareImageBytes(await file.readAsBytes());
      _insertBlock(
        buildImageBlock(
          name: file.name,
          bytes: bytes,
          mimeType: imageMimeTypeFor(file),
        ),
      );
    } catch (error) {
      _showAttachmentError('image', error);
    }
  }

  Future<void> _addFileAttachment() async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      _insertBlock(buildFileBlock(name: file.name, bytes: bytes));
    } catch (error) {
      _showAttachmentError('file', error);
    }
  }

  void _showAttachmentError(String kind, Object error) {
    debugPrint('Could not add $kind: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Could not add $kind')));
  }

  void _showBackgroundModal() {
    NoteBackgroundBottomSheet.show(
      context: context,
      currentColorValue: _colorValue,
      currentImageUrl: _imageUrl,
      onColorSelected: (color) {
        setState(() {
          _colorValue = color;
        });
      },
      onImageSelected: (url) {
        setState(() {
          _imageUrl = url;
        });
      },
      onImageRemoved: () {
        setState(() {
          _imageUrl = null;
        });
      },
    );
  }

  Widget _buildBlockTile(NoteBlock block, int index, double? viewportHeight) {
    final isText = block.type == NoteBlockType.text;
    return NoteBlockTile(
      block: block,
      tileKey: ValueKey(block.id),
      index: index,
      blockCount: _blocks.length,
      viewportHeight: viewportHeight,
      isOnlyBlock: _blocks.length == 1 && _blocks.first.id == block.id,
      hasBackgroundImage: _imageUrl != null,
      textController: isText ? _getTextController(block) : null,
      textFocusNode: isText ? _getTextFocusNode(block) : null,
      contentInsertionConfiguration: isText
          ? _contentInsertionConfiguration(block)
          : null,
      showAddAbove: index == 0 || _blocks[index - 1].type != NoteBlockType.text,
      onBlockChanged: (updated) {
        setState(() {
          _blocks[index] = updated;
        });
      },
      onBlockDeleted: _removeBlockAt,
      onLineAbove: () => _insertLineAbove(index),
      onLineBelow: () => _insertLineBelow(index),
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
          backgroundColor: resolvedColor,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _handleBack,
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.label_outline_rounded),
              tooltip: 'Labels',
              onPressed: _showLabelsModal,
            ),
            IconButton(
              icon: const Icon(Icons.info_outline_rounded),
              tooltip: 'Note details',
              onPressed: _showNoteInfoDialog,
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24.0,
                            vertical: 8.0,
                          ),
                          header: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_imageUrl != null &&
                                  _imageUrl!.trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: EditorContentWidth(
                                    child: NoteImageAttachment(
                                      imageUrl: _imageUrl!,
                                      fit: BoxFit.fitWidth,
                                      width: double.infinity,
                                      cacheWidth: 1080,
                                      borderRadius: SensusShapes.cardRadius,
                                    ),
                                  ),
                                ),
                              TextField(
                                controller: _titleController,
                                maxLines: 1,
                                textInputAction: TextInputAction.next,
                                style: theme.textTheme.headlineMedium,
                                decoration: InputDecoration(
                                  hintText: 'Title',
                                  hintStyle: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                        color: theme.colorScheme.outline
                                            .withValues(alpha: 0.6),
                                      ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                  isDense: true,
                                ),
                                contentInsertionConfiguration:
                                    ContentInsertionConfiguration(
                                      onContentInserted:
                                          _insertKeyboardContentAfterTitle,
                                    ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                          footer: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (_blocks.isNotEmpty &&
                                  _blocks.last.type == NoteBlockType.text) {
                                _getTextFocusNode(_blocks.last).requestFocus();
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
                            return AnimatedBuilder(
                              animation: animation,
                              builder: (context, child) {
                                final t = Curves.easeInOut.transform(
                                  animation.value,
                                );
                                final theme = Theme.of(context);
                                return Material(
                                  elevation: lerpDouble(
                                    0,
                                    theme.cardTheme.elevation ?? 3,
                                    t,
                                  )!,
                                  color: theme.colorScheme.surfaceContainerHigh,
                                  shadowColor: theme.colorScheme.shadow
                                      .withValues(alpha: 0.25),
                                  borderRadius: SensusShapes.cardRadius,
                                  child: child,
                                );
                              },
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
                left: 16,
                bottom: 16,
                child: EditorFormatBar(
                  controller: _activeTextController,
                  contentFocusNode: _activeTextFocusNode,
                  mode: _barMode,
                  onModeChanged: (mode) {
                    setState(() {
                      _barMode = mode;
                    });
                  },
                  onBackgroundPressed: _showBackgroundModal,
                  onAddPressed: _openAddModal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
