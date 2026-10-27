import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../models/note.dart';
import '../navigation/dual_origin_page_route.dart';
import '../repositories/notes_repository.dart';
import '../screens/note_editor_screen.dart';
import '../theme/sensus_icons.dart';
import '../theme/sensus_shapes.dart';
import '../utils/attachment_builder.dart';
import '../utils/image_utils.dart';
import 'note_add_bottom_sheet.dart';

class ExpandableFab extends StatefulWidget {
  final NotesRepository repository;
  final ValueChanged<bool>? onExpansionChanged;

  const ExpandableFab({
    super.key,
    required this.repository,
    this.onExpansionChanged,
  });

  @override
  State<ExpandableFab> createState() => ExpandableFabState();
}

class ExpandableFabState extends State<ExpandableFab>
    with SingleTickerProviderStateMixin {
  final Map<NoteAddOption, GlobalKey> _optionKeys = {
    for (final option in NoteAddOption.values) option: GlobalKey(),
  };
  final GlobalKey _textButtonKey = GlobalKey();

  late final AnimationController _controller;
  late final Animation<double> _expandAnimation;
  late final Animation<double> _rotationAnimation;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      value: 0.0,
      duration: const Duration(milliseconds: 250),
      reverseDuration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.fastOutSlowIn,
      reverseCurve: Curves.easeInQuad,
    );
    _rotationAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.fastOutSlowIn),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void toggle() {
    setState(() {
      _isOpen = !_isOpen;
      if (_isOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
      widget.onExpansionChanged?.call(_isOpen);
    });
  }

  void close() {
    if (_isOpen) {
      setState(() {
        _isOpen = false;
        _controller.reverse();
        widget.onExpansionChanged?.call(false);
      });
    }
  }

  Widget _buildItemContent(ThemeData theme, IconData icon, String label) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: theme.colorScheme.onSurfaceVariant,
              size: SensusIconSizes.standard,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleOption(BuildContext context, NoteAddOption option) {
    switch (option) {
      case NoteAddOption.image:
        _pickAndCreateImageNote(context);
      case NoteAddOption.file:
        _pickAndCreateFileNote(context);
      case NoteAddOption.checklist ||
          NoteAddOption.drawing ||
          NoteAddOption.audio ||
          NoteAddOption.table:
        _openNoteWithOptions(
          context,
          option: option,
          key: _optionKeys[option]!,
          child: _buildItemContent(
            Theme.of(context),
            option.icon,
            option.label,
          ),
        );
    }
  }

  Widget _buildOptionButton(
    ThemeData theme, {
    required GlobalKey key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: FloatingActionButton.extended(
        heroTag: null,
        key: key,
        elevation: kFloatingActionButtonElevation,
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        foregroundColor: theme.colorScheme.onSurfaceVariant,
        icon: Icon(icon, size: SensusIconSizes.standard),
        label: Text(label),
        onPressed: onTap,
      ),
    );
  }

  void _openNoteWithOptions(
    BuildContext context, {
    NoteAddOption? option,
    Note? initialNote,
    required GlobalKey key,
    required Widget child,
  }) {
    final renderBox = key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      close();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => NoteEditorScreen(
            repository: widget.repository,
            initialAddOption: option,
            initialNote: initialNote,
          ),
        ),
      );
      return;
    }

    Rect startRect;
    try {
      final navigator =
          Navigator.of(context).context.findRenderObject() as RenderBox?;
      startRect = navigator != null && navigator.hasSize
          ? MatrixUtils.transformRect(
              renderBox.getTransformTo(navigator),
              Offset.zero & renderBox.size,
            )
          : (renderBox.localToGlobal(Offset.zero) & renderBox.size);
    } catch (error) {
      debugPrint('FAB origin measurement failed, using local origin: $error');
      startRect = renderBox.localToGlobal(Offset.zero) & renderBox.size;
    }

    close();

    final theme = Theme.of(context);
    final buttonColor = theme.colorScheme.surfaceContainerHighest;

    try {
      Navigator.of(context).push(
        DualOriginPageRoute(
          startRect: startRect,
          startColor: buttonColor,
          startClosedChild: Material(
            color: buttonColor,
            shape: RoundedRectangleBorder(
              borderRadius: SensusShapes.cardRadius,
            ),
            child: child,
          ),
          builder: (context) => NoteEditorScreen(
            repository: widget.repository,
            initialAddOption: option,
            initialNote: initialNote,
          ),
        ),
      );
    } catch (error) {
      debugPrint('Dual origin route unavailable, using default route: $error');
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => NoteEditorScreen(
            repository: widget.repository,
            initialAddOption: option,
            initialNote: initialNote,
          ),
        ),
      );
    }
  }

  Future<void> _pickAndCreateImageNote(BuildContext context) async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final bytes = await prepareImageBytes(await file.readAsBytes());
      if (!context.mounted) return;
      _openNoteWithOptions(
        context,
        initialNote: Note(
          id: const Uuid().v4(),
          title: '',
          blocks: [
            buildImageBlock(
              name: file.name,
              bytes: bytes,
              mimeType: imageMimeTypeFor(file),
            ),
          ],
        ),
        key: _optionKeys[NoteAddOption.image]!,
        child: _buildItemContent(
          Theme.of(context),
          Icons.image_outlined,
          'Image',
        ),
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not add image: $error')));
      }
    }
  }

  Future<void> _pickAndCreateFileNote(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!context.mounted) return;
      _openNoteWithOptions(
        context,
        initialNote: Note(
          id: const Uuid().v4(),
          title: '',
          blocks: [buildFileBlock(name: file.name, bytes: bytes)],
        ),
        key: _optionKeys[NoteAddOption.file]!,
        child: _buildItemContent(
          Theme.of(context),
          Icons.attach_file_rounded,
          'File',
        ),
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not add file: $error')));
      }
    }
  }

  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        AnimatedBuilder(
          animation: _expandAnimation,
          builder: (context, child) {
            return Visibility(
              visible: _expandAnimation.value > 0.01,
              child: Opacity(
                opacity: _expandAnimation.value,
                child: Transform.translate(
                  offset: Offset(0, 16 * (1 - _expandAnimation.value)),
                  child: child,
                ),
              ),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final option in NoteAddOption.values)
                _buildOptionButton(
                  theme,
                  key: _optionKeys[option]!,
                  icon: option.icon,
                  label: option.label,
                  onTap: () => _handleOption(context, option),
                ),
              _buildOptionButton(
                theme,
                key: _textButtonKey,
                icon: Icons.edit_note_rounded,
                label: 'Text',
                onTap: () => _openNoteWithOptions(
                  context,
                  key: _textButtonKey,
                  child: _buildItemContent(
                    theme,
                    Icons.edit_note_rounded,
                    'Text',
                  ),
                ),
              ),
            ],
          ),
        ),
        FloatingActionButton(
          onPressed: toggle,
          child: AnimatedBuilder(
            animation: _rotationAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _rotationAnimation.value * (math.pi / 4),
                child: child,
              );
            },
            child: const Icon(Icons.add_rounded, size: SensusIconSizes.display),
          ),
        ),
      ],
    );
  }
}
