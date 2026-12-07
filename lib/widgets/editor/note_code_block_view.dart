import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/code_editing_controller.dart';
import '../../controllers/note_search_controller.dart';
import '../../models/note_code_block.dart';
import '../../theme/sensus_tokens.dart';
import '../../utils/code_languages.dart';
import '../common/sensus_snack_bar.dart';

class NoteCodeBlockView extends StatefulWidget {
  final NoteCodeBlock codeBlock;
  final ValueChanged<NoteCodeBlock> onChanged;
  final VoidCallback onDeleted;
  final bool showDeleteAction;
  final NoteSearchController? searchController;
  final String? blockId;

  const NoteCodeBlockView({
    super.key,
    required this.codeBlock,
    required this.onChanged,
    required this.onDeleted,
    this.showDeleteAction = true,
    this.searchController,
    this.blockId,
  });

  @override
  State<NoteCodeBlockView> createState() => _NoteCodeBlockViewState();
}

class _NoteCodeBlockViewState extends State<NoteCodeBlockView> {
  static const double _maxCodeViewportHeight = 320.0;

  late final CodeEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = CodeEditingController(
      text: widget.codeBlock.code,
      language: widget.codeBlock.language,
    );
    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
  }

  @override
  void didUpdateWidget(covariant NoteCodeBlockView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.codeBlock.language != _controller.language) {
      _controller.language = widget.codeBlock.language;
    }
    if (widget.codeBlock.code != _controller.text) {
      final prevSelection = _controller.selection;
      final newLen = widget.codeBlock.code.length;
      final clampedSelection = prevSelection.isValid
          ? TextSelection(
              baseOffset: prevSelection.baseOffset.clamp(0, newLen),
              extentOffset: prevSelection.extentOffset.clamp(0, newLen),
            )
          : TextSelection.collapsed(offset: newLen);
      _controller.value = TextEditingValue(
        text: widget.codeBlock.code,
        selection: clampedSelection,
      );
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.tab ||
        HardwareKeyboard.instance.isShiftPressed ||
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isAltPressed ||
        HardwareKeyboard.instance.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    final sel = _controller.selection;
    if (!sel.isValid) return KeyEventResult.ignored;
    const indent = '  ';
    final nextText = _controller.text.replaceRange(sel.start, sel.end, indent);
    final nextOffset = sel.start + indent.length;
    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextOffset),
    );
    widget.onChanged(widget.codeBlock.copyWith(code: nextText));
    return KeyEventResult.handled;
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _controller.text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(SensusSnackBar(content: Text('Code copied')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final codeStyle = theme.textTheme.bodyMedium?.copyWith(
      fontFamily: SensusTheme.codeFontFamily,
    );
    final codeStrutStyle = codeStyle != null
        ? StrutStyle.fromTextStyle(codeStyle, forceStrutHeight: true)
        : null;

    _controller.updateSearchHighlight(
      query: widget.searchController?.searchQuery ?? '',
      activeRange: widget.searchController?.activeMatchFor(
        widget.blockId ?? '',
        widget.codeBlock.id,
      ),
      isTargetActive:
          widget.searchController?.isTargetActive(
            widget.blockId ?? '',
            widget.codeBlock.id,
          ) ??
          false,
    );

    final normalizedLanguage = CodeLanguages.normalize(
      widget.codeBlock.language,
    );

    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SensusSpacing.md,
              vertical: SensusSpacing.xs,
            ),
            child: Row(
              children: [
                MenuAnchor(
                  builder: (context, menuController, child) {
                    return TextButton(
                      onPressed: () {
                        if (menuController.isOpen) {
                          menuController.close();
                        } else {
                          menuController.open();
                        }
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(CodeLanguages.labelFor(normalizedLanguage)),
                          const SizedBox(width: SensusSpacing.xs),
                          const Icon(Icons.arrow_drop_down_rounded),
                        ],
                      ),
                    );
                  },
                  menuChildren: [
                    for (final option in CodeLanguages.options)
                      MenuItemButton(
                        trailingIcon: option.id == normalizedLanguage
                            ? const Icon(Icons.check_rounded)
                            : null,
                        onPressed: () {
                          widget.onChanged(
                            widget.codeBlock.copyWith(language: option.id),
                          );
                        },
                        child: Text(option.label),
                      ),
                  ],
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.content_copy_rounded),
                  tooltip: 'Copy code',
                  onPressed: _copyCode,
                ),
                if (widget.showDeleteAction) ...[
                  const SizedBox(width: SensusSpacing.xs),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    tooltip: 'Delete code block',
                    onPressed: widget.onDeleted,
                  ),
                ],
              ],
            ),
          ),
          const Divider(),
          ColoredBox(
            color: theme.colorScheme.surfaceContainerLow,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: _maxCodeViewportHeight,
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(SensusSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _controller,
                        builder: (context, value, _) {
                          final lineCount =
                              '\n'.allMatches(value.text).length + 1;
                          final lineNumbers = List<String>.generate(
                            lineCount,
                            (i) => '${i + 1}',
                          ).join('\n');
                          return Text(
                            lineNumbers,
                            textAlign: TextAlign.right,
                            style: codeStyle?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            strutStyle: codeStrutStyle,
                          );
                        },
                      ),
                      const SizedBox(width: SensusSpacing.md),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minWidth: constraints.maxWidth,
                                ),
                                child: IntrinsicWidth(
                                  child: TextField(
                                    controller: _controller,
                                    focusNode: _focusNode,
                                    style: codeStyle,
                                    strutStyle: codeStrutStyle,
                                    maxLines: null,
                                    keyboardType: TextInputType.multiline,
                                    decoration: const InputDecoration.collapsed(
                                      hintText: 'Code',
                                    ),
                                    onChanged: (value) {
                                      widget.onChanged(
                                        widget.codeBlock.copyWith(code: value),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
