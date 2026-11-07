import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import '../../controllers/note_search_controller.dart';
import '../../controllers/rich_markdown_editing_controller.dart';
import '../../models/format_state.dart';
import '../../theme/sensus_tokens.dart';
import '../common/floating_toolbar.dart';

class EditorFormatBar extends StatefulWidget {
  final RichMarkdownEditingController controller;
  final FocusNode contentFocusNode;
  final EditorBarMode mode;
  final ValueChanged<EditorBarMode> onModeChanged;
  final VoidCallback? onBackgroundPressed;
  final VoidCallback? onAddPressed;
  final Color? backgroundColor;
  final NoteSearchController? searchController;
  final ValueChanged<String>? onSearchQueryChanged;

  const EditorFormatBar({
    super.key,
    required this.controller,
    required this.contentFocusNode,
    required this.mode,
    required this.onModeChanged,
    this.onBackgroundPressed,
    this.onAddPressed,
    this.backgroundColor,
    this.searchController,
    this.onSearchQueryChanged,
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
      text:
          widget.searchController?.searchQuery ?? widget.controller.searchQuery,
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.searchController?.clearSearch();
        widget.controller.clearSearch();
      });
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

    return FloatingToolbar(
      color: widget.backgroundColor,
      child: AnimatedSize(
        duration: Durations.medium2,
        curve: Easing.standard,
        alignment: Alignment.centerLeft,
        child: AnimatedSwitcher(
          duration: Durations.medium2,
          switchInCurve: Easing.standard,
          switchOutCurve: Easing.standard,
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
    );
  }

  Widget _buildCollapsedBar(ThemeData theme) {
    return SizedBox(
      key: const ValueKey('collapsed_bar'),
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
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final state = widget.controller.formatState;
          final Widget headingIcon = switch (state.headingLevel) {
            HeadingLevel.normal => const Icon(Icons.notes_rounded),
            HeadingLevel.h1 => Text(
              'H1',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            HeadingLevel.h2 => Text(
              'H2',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          };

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
                onPressed: () => _runAction(widget.controller.toggleUnderline),
              ),
              _buildFormatButton(
                icon: Icons.format_strikethrough_rounded,
                tooltip: 'Strikethrough',
                isSelected: state.isStrikethrough,
                onPressed: () =>
                    _runAction(widget.controller.toggleStrikethrough),
              ),
              PopupMenuButton<HeadingLevel>(
                tooltip: 'Heading style',
                icon: headingIcon,
                initialValue: state.headingLevel,
                onSelected: (level) {
                  _runAction(() => widget.controller.setHeadingLevel(level));
                },
                itemBuilder: (context) => [
                  PopupMenuItem<HeadingLevel>(
                    value: HeadingLevel.normal,
                    child: Row(
                      children: [
                        const Icon(Icons.notes_rounded),
                        const SizedBox(width: SensusSpacing.md),
                        Text('Normal', style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  PopupMenuItem<HeadingLevel>(
                    value: HeadingLevel.h1,
                    child: Row(
                      children: [
                        Text('H1', style: theme.textTheme.titleMedium),
                        const SizedBox(width: SensusSpacing.md),
                        Text('Heading 1', style: theme.textTheme.headlineSmall),
                      ],
                    ),
                  ),
                  PopupMenuItem<HeadingLevel>(
                    value: HeadingLevel.h2,
                    child: Row(
                      children: [
                        Text('H2', style: theme.textTheme.titleMedium),
                        const SizedBox(width: SensusSpacing.md),
                        Text('Heading 2', style: theme.textTheme.titleLarge),
                      ],
                    ),
                  ),
                ],
              ),
              IconButton(
                focusNode: _nonFocusable,
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Close formatting',
                onPressed: () => widget.onModeChanged(EditorBarMode.collapsed),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    final searchCtrl = widget.searchController;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final barWidth = (screenWidth - SensusSpacing.lg * 2).clamp(
      0.0,
      SensusBreakpoints.compactMaxWidth,
    );
    return SizedBox(
      key: const ValueKey('search_bar'),
      width: barWidth,
      child: ListenableBuilder(
        listenable: searchCtrl ?? widget.controller,
        builder: (context, _) {
          final hasMatches = searchCtrl != null
              ? searchCtrl.hasMatches
              : widget.controller.searchMatches.isNotEmpty;
          final currentIdx = searchCtrl != null
              ? searchCtrl.currentMatchIndex
              : widget.controller.currentMatchIndex;
          final matchCount = searchCtrl != null
              ? searchCtrl.matchCount
              : widget.controller.searchMatches.length;
          final query = searchCtrl != null
              ? searchCtrl.searchQuery
              : widget.controller.searchQuery;
          final matchText = query.trim().isEmpty
              ? ''
              : '${hasMatches ? currentIdx + 1 : 0}/$matchCount';

          void handleNext() {
            if (searchCtrl != null) {
              searchCtrl.nextMatch();
            } else {
              widget.controller.nextMatch();
            }
          }

          void handlePrevious() {
            if (searchCtrl != null) {
              searchCtrl.previousMatch();
            } else {
              widget.controller.previousMatch();
            }
          }

          void handleClear() {
            if (searchCtrl != null) {
              searchCtrl.clearSearch();
            }
            widget.controller.clearSearch();
          }

          return Padding(
            padding: const EdgeInsets.only(left: SensusSpacing.md),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: SensusSpacing.sm),
                Expanded(
                  child: Focus(
                    onKeyEvent: (node, event) {
                      if (event is KeyDownEvent &&
                          event.logicalKey == LogicalKeyboardKey.enter) {
                        if (HardwareKeyboard.instance.isShiftPressed) {
                          handlePrevious();
                        } else {
                          handleNext();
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
                      decoration: const InputDecoration.collapsed(
                        hintText: 'Find in note',
                      ),
                      onChanged: (val) {
                        widget.onSearchQueryChanged?.call(val);
                        if (searchCtrl == null) {
                          widget.controller.setSearchQuery(val);
                        }
                      },
                      onSubmitted: (_) {
                        handleNext();
                        _searchFocusNode.requestFocus();
                      },
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                  tooltip: 'Previous match',
                  onPressed: hasMatches ? handlePrevious : null,
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  tooltip: 'Next match',
                  onPressed: hasMatches ? handleNext : null,
                ),
                if (matchText.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SensusSpacing.xs,
                    ),
                    child: Text(
                      matchText,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Close search',
                  onPressed: () {
                    handleClear();
                    widget.onModeChanged(EditorBarMode.collapsed);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
