import 'package:flutter/material.dart';

import '../theme/sensus_metrics.dart';

import 'package:flutter/services.dart';

import '../controllers/rich_markdown_editing_controller.dart';
import '../models/format_state.dart';
import '../theme/sensus_icons.dart';
import '../theme/sensus_shapes.dart';

class EditorFormatBar extends StatefulWidget {
  final RichMarkdownEditingController controller;
  final FocusNode contentFocusNode;
  final EditorBarMode mode;
  final ValueChanged<EditorBarMode> onModeChanged;
  final VoidCallback? onBackgroundPressed;
  final VoidCallback? onAddPressed;

  const EditorFormatBar({
    super.key,
    required this.controller,
    required this.contentFocusNode,
    required this.mode,
    required this.onModeChanged,
    this.onBackgroundPressed,
    this.onAddPressed,
  });

  @override
  State<EditorFormatBar> createState() => _EditorFormatBarState();
}

final FocusNode _nonFocusable = FocusNode(
  canRequestFocus: false,
  skipTraversal: true,
);

class _EditorFormatBarState extends State<EditorFormatBar> {
  late final TextEditingController _searchFieldController;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _searchFieldController = TextEditingController(
      text: widget.controller.searchQuery,
    );
    _searchFocusNode = FocusNode();
  }

  @override
  void didUpdateWidget(EditorFormatBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mode == EditorBarMode.search &&
        oldWidget.mode != EditorBarMode.search) {
      _searchFocusNode.requestFocus();
    } else if (widget.mode != EditorBarMode.search &&
        oldWidget.mode == EditorBarMode.search) {
      _searchFieldController.clear();
      widget.controller.clearSearch();
    }
  }

  @override
  void dispose() {
    _searchFieldController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _runAction(VoidCallback action) {
    action();
    if (!widget.contentFocusNode.hasFocus) {
      widget.contentFocusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final Widget currentChild;
    switch (widget.mode) {
      case EditorBarMode.collapsed:
        currentChild = _buildCollapsedBar(theme);
        break;
      case EditorBarMode.formatting:
        currentChild = _buildExpandedBar(theme);
        break;
      case EditorBarMode.search:
        currentChild = _buildSearchBar(theme);
        break;
    }

    return Material(
      elevation: kFloatingSurfaceElevation,
      shape: const StadiumBorder(),
      color: theme.colorScheme.surfaceContainerHighest,
      clipBehavior: Clip.antiAlias,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 300),
        curve: Curves.fastOutSlowIn,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          height: SensusMetrics.floatingBarHeight,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.fastOutSlowIn,
            switchOutCurve: Curves.fastOutSlowIn,
            layoutBuilder: (currentChild, previousChildren) {
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ...previousChildren.map(
                    (child) => Positioned(left: 0, top: 0, child: child),
                  ),
                  if (currentChild != null) currentChild,
                ],
              );
            },
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: currentChild,
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedBar(ThemeData theme) {
    return SizedBox(
      key: const ValueKey('collapsed_bar'),
      height: SensusMetrics.floatingBarHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              focusNode: _nonFocusable,
              icon: const Icon(Icons.text_format_rounded),
              tooltip: 'Format text',
              onPressed: () => widget.onModeChanged(EditorBarMode.formatting),
            ),
            IconButton(
              focusNode: _nonFocusable,
              icon: const Icon(Icons.search_rounded),
              tooltip: 'Find in note',
              onPressed: () => widget.onModeChanged(EditorBarMode.search),
            ),
            IconButton(
              key: const ValueKey('background_button'),
              focusNode: _nonFocusable,
              icon: const Icon(Icons.palette_outlined),
              tooltip: 'Note background',
              onPressed: widget.onBackgroundPressed,
            ),
            IconButton(
              key: const ValueKey('add_button'),
              focusNode: _nonFocusable,
              icon: const Icon(Icons.add_circle_outline_rounded),
              tooltip: 'Add to note',
              onPressed: widget.onAddPressed,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatButton({
    required IconData icon,
    required String tooltip,
    required bool isSelected,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      isSelected: isSelected,
      tooltip: tooltip,
      focusNode: _nonFocusable,
      icon: Icon(icon),
      onPressed: onPressed,
    );
  }

  Widget _buildExpandedBar(ThemeData theme) {
    return SizedBox(
      key: const ValueKey('expanded_bar'),
      height: SensusMetrics.floatingBarHeight,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final state = widget.controller.formatState;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildFormatButton(
                  icon: Icons.format_bold_rounded,
                  tooltip: 'Bold',
                  isSelected: state.isBold,
                  onPressed: () => _runAction(widget.controller.toggleBold),
                ),
                _buildFormatButton(
                  icon: Icons.format_italic_rounded,
                  tooltip: 'Italic',
                  isSelected: state.isItalic,
                  onPressed: () => _runAction(widget.controller.toggleItalic),
                ),
                _buildFormatButton(
                  icon: Icons.format_underlined_rounded,
                  tooltip: 'Underline',
                  isSelected: state.isUnderline,
                  onPressed: () =>
                      _runAction(widget.controller.toggleUnderline),
                ),
                _buildFormatButton(
                  icon: Icons.format_strikethrough_rounded,
                  tooltip: 'Strikethrough',
                  isSelected: state.isStrikethrough,
                  onPressed: () =>
                      _runAction(widget.controller.toggleStrikethrough),
                ),
                const SizedBox(width: 4),
                SegmentedButton<HeadingLevel>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: [
                    const ButtonSegment<HeadingLevel>(
                      value: HeadingLevel.normal,
                      icon: Icon(
                        Icons.notes_rounded,
                        size: SensusIconSizes.compact,
                      ),
                      tooltip: 'Normal text',
                    ),
                    ButtonSegment<HeadingLevel>(
                      value: HeadingLevel.h1,
                      label: Text(
                        'H1',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      tooltip: 'Heading 1',
                    ),
                    ButtonSegment<HeadingLevel>(
                      value: HeadingLevel.h2,
                      label: Text(
                        'H2',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      tooltip: 'Heading 2',
                    ),
                  ],
                  selected: {state.headingLevel},
                  onSelectionChanged: (selected) {
                    _runAction(
                      () => widget.controller.setHeadingLevel(selected.first),
                    );
                  },
                ),
                const SizedBox(width: 4),
                IconButton(
                  focusNode: _nonFocusable,
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Close formatting',
                  onPressed: () =>
                      widget.onModeChanged(EditorBarMode.collapsed),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    return SizedBox(
      key: const ValueKey('search_bar'),
      height: SensusMetrics.floatingBarHeight,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final matches = widget.controller.searchMatches;
            final currentIdx = widget.controller.currentMatchIndex;
            final hasMatches = matches.isNotEmpty;
            final matchText = widget.controller.searchQuery.trim().isEmpty
                ? ''
                : '${hasMatches ? currentIdx + 1 : 0}/${matches.length}';

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_rounded,
                  size: SensusIconSizes.standard,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: SensusMetrics.searchFieldWidth,
                  child: Focus(
                    onKeyEvent: (node, event) {
                      if (event is KeyDownEvent &&
                          event.logicalKey == LogicalKeyboardKey.enter) {
                        if (HardwareKeyboard.instance.isShiftPressed) {
                          widget.controller.previousMatch();
                        } else {
                          widget.controller.nextMatch();
                        }
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: TextField(
                      controller: _searchFieldController,
                      focusNode: _searchFocusNode,
                      style: theme.textTheme.bodyMedium,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Find in note...',
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (val) {
                        widget.controller.setSearchQuery(val);
                      },
                      onSubmitted: (_) {
                        widget.controller.nextMatch();
                        _searchFocusNode.requestFocus();
                      },
                    ),
                  ),
                ),
                if (matchText.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      matchText,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                  tooltip: 'Previous match',
                  onPressed: hasMatches
                      ? widget.controller.previousMatch
                      : null,
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  tooltip: 'Next match',
                  onPressed: hasMatches ? widget.controller.nextMatch : null,
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Close search',
                  onPressed: () {
                    widget.controller.clearSearch();
                    widget.onModeChanged(EditorBarMode.collapsed);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
