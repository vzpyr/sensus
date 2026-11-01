import 'package:flutter/material.dart';

final ValueNotifier<Object?> _noController = ValueNotifier<Object?>(null);

class PillSearchBar extends StatelessWidget {
  final bool isSearchActive;
  final VoidCallback onLeadingPressed;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;
  final Widget? trailingAction;
  final List<Widget>? trailingActions;

  const PillSearchBar({
    super.key,
    required this.isSearchActive,
    required this.onLeadingPressed,
    this.onTap,
    this.onChanged,
    this.controller,
    this.focusNode,
    this.hintText = 'Search your notes',
    this.trailingAction,
    this.trailingActions,
  });

  @override
  Widget build(BuildContext context) {
    return SearchBar(
      controller: controller,
      focusNode: focusNode,
      hintText: hintText,
      leading: IconButton(
        icon: AnimatedSwitcher(
          duration: Durations.medium1,
          switchInCurve: Easing.standard,
          switchOutCurve: Easing.standard,
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: isSearchActive
              ? const Icon(Icons.arrow_back_rounded, key: ValueKey('arrow'))
              : const Icon(Icons.menu_rounded, key: ValueKey('menu')),
        ),
        tooltip: isSearchActive ? 'Close search' : 'Open navigation',
        onPressed: onLeadingPressed,
      ),
      trailing: [
        if (trailingActions != null)
          ...trailingActions!
        else if (trailingAction != null)
          trailingAction!,
        ListenableBuilder(
          listenable: controller ?? _noController,
          builder: (context, _) {
            final showClear =
                isSearchActive &&
                controller != null &&
                controller!.text.isNotEmpty;
            if (!showClear) return const SizedBox.shrink();
            return IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Clear search',
              onPressed: () {
                controller?.clear();
                onChanged?.call('');
              },
            );
          },
        ),
      ],
      onTap: onTap,
      onChanged: onChanged,
    );
  }
}
