import 'package:flutter/material.dart';
import '../theme/sensus_tokens.dart';

final ValueNotifier<Object?> _noController = ValueNotifier<Object?>(null);

class PillSearchBar extends StatelessWidget {
  final bool isSearchActive;
  final VoidCallback onLeadingPressed;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;

  const PillSearchBar({
    super.key,
    required this.isSearchActive,
    required this.onLeadingPressed,
    this.onTap,
    this.onChanged,
    this.controller,
    this.focusNode,
    this.hintText = 'Search your notes',
  });

  @override
  Widget build(BuildContext context) {
    return SearchBar(
      controller: controller,
      focusNode: focusNode,
      hintText: hintText,
      leading: IconButton(
        icon: AnimatedSwitcher(
          duration: SensusMotion.moderate,
          switchInCurve: Curves.fastOutSlowIn,
          switchOutCurve: Curves.fastOutSlowIn,
          transitionBuilder: (child, animation) {
            return RotationTransition(
              turns: child.key == const ValueKey('arrow')
                  ? Tween<double>(begin: -SensusOpacity.light, end: SensusOpacity.transparent).animate(animation)
                  : Tween<double>(begin: SensusOpacity.light, end: SensusOpacity.transparent).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            );
          },
          child: isSearchActive
              ? const Icon(Icons.arrow_back_rounded, key: ValueKey('arrow'))
              : const Icon(Icons.menu_rounded, key: ValueKey('menu')),
        ),
        onPressed: onLeadingPressed,
      ),
      trailing: [
        ListenableBuilder(
          listenable: controller ?? _noController,
          builder: (context, _) {
            final showClear =
                isSearchActive &&
                controller != null &&
                controller!.text.isNotEmpty;
            return AnimatedScale(
              scale: showClear ? SensusOpacity.opaque : SensusOpacity.transparent,
              duration: SensusMotion.fast,
              curve: Curves.fastOutSlowIn,
              child: AnimatedOpacity(
                opacity: showClear ? SensusOpacity.opaque : SensusOpacity.transparent,
                duration: SensusMotion.fast,
                curve: Curves.fastOutSlowIn,
                child: IgnorePointer(
                  ignoring: !showClear,
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, size: SensusIconSizes.compact),
                    onPressed: () {
                      controller?.clear();
                      onChanged?.call('');
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ],
      onTap: onTap,
      onChanged: onChanged,
    );
  }
}
