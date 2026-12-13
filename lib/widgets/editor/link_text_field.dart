import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/sensus_tokens.dart';
import '../../utils/link_detector.dart';
import '../common/sensus_snack_bar.dart';

const Map<ShortcutActivator, Intent>
_arrowShortcuts = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.arrowLeft):
      ExtendSelectionByCharacterIntent(forward: false, collapseSelection: true),
  SingleActivator(LogicalKeyboardKey.arrowRight):
      ExtendSelectionByCharacterIntent(forward: true, collapseSelection: true),
  SingleActivator(
    LogicalKeyboardKey.arrowUp,
  ): ExtendSelectionVerticallyToAdjacentLineIntent(
    forward: false,
    collapseSelection: true,
  ),
  SingleActivator(
    LogicalKeyboardKey.arrowDown,
  ): ExtendSelectionVerticallyToAdjacentLineIntent(
    forward: true,
    collapseSelection: true,
  ),
};

class LinkTextField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final ValueChanged<String> onChanged;
  final ContentInsertionConfiguration? contentInsertionConfiguration;

  const LinkTextField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.focusNode,
    this.hintText,
    this.contentInsertionConfiguration,
  });

  @override
  State<LinkTextField> createState() => _LinkTextFieldState();
}

class _LinkTextFieldState extends State<LinkTextField> {
  final MenuController _menuController = MenuController();
  String? _activeUrl;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_handleTextChanged);
    widget.focusNode?.addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(covariant LinkTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleTextChanged);
      widget.controller?.addListener(_handleTextChanged);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChanged);
      widget.focusNode?.addListener(_handleFocusChanged);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_handleTextChanged);
    widget.focusNode?.removeListener(_handleFocusChanged);
    super.dispose();
  }

  void _handleFocusChanged() {
    if (widget.focusNode?.hasFocus == false) {
      _menuController.close();
    }
  }

  void _handleTextChanged() {
    if (_activeUrl == null) return;
    final controller = widget.controller;
    final selection = controller?.selection;
    if (controller == null || selection == null || !selection.isValid) {
      _menuController.close();
      setState(() {
        _activeUrl = null;
      });
      return;
    }
    final link = LinkDetector.linkAt(controller.text, selection.baseOffset);
    if (link?.url != _activeUrl) {
      _menuController.close();
      setState(() {
        _activeUrl = null;
      });
    }
  }

  void _handleTap() {
    final controller = widget.controller;
    final selection = controller?.selection;
    if (controller == null || selection == null || !selection.isValid) {
      _menuController.close();
      return;
    }

    final link = LinkDetector.linkAt(controller.text, selection.baseOffset);
    if (link == null) {
      _menuController.close();
      if (_activeUrl != null) {
        setState(() {
          _activeUrl = null;
        });
      }
      return;
    }

    setState(() {
      _activeUrl = link.url;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _activeUrl != link.url) return;
      _menuController.open();
    });
  }

  Future<void> _openActiveLink() async {
    final url = _activeUrl;
    _menuController.close();
    if (url == null) return;

    final uri = Uri.tryParse(url);
    if (uri == null) return;

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SensusSnackBar(content: const Text('Could not open link')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SensusSnackBar(content: Text('Could not open link: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeUrl = _activeUrl;

    return MenuAnchor(
      controller: _menuController,
      crossAxisUnconstrained: false,
      menuChildren: [
        if (activeUrl != null)
          MenuItemButton(
            onPressed: _openActiveLink,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.open_in_new_rounded),
                const SizedBox(width: SensusSpacing.sm),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Open link', style: theme.textTheme.labelLarge),
                      Text(
                        activeUrl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
      builder: (context, controller, child) => Shortcuts(
        shortcuts: _arrowShortcuts,
        child: TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          maxLines: null,
          textAlignVertical: TextAlignVertical.top,
          keyboardType: TextInputType.multiline,
          decoration: InputDecoration.collapsed(hintText: widget.hintText),
          onChanged: widget.onChanged,
          onTap: _handleTap,
          contentInsertionConfiguration: widget.contentInsertionConfiguration,
        ),
      ),
    );
  }
}
