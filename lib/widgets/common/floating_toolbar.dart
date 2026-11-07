import 'package:flutter/material.dart';

import '../../theme/sensus_tokens.dart';

class FloatingPill extends StatelessWidget {
  final Widget child;
  final Color? color;

  const FloatingPill({super.key, required this.child, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      shape: const StadiumBorder(),
      color: color ?? theme.colorScheme.surfaceContainerHighest,
      child: child,
    );
  }
}

class FloatingToolbar extends StatelessWidget {
  final bool isVisible;
  final Widget child;
  final Color? color;

  const FloatingToolbar({
    super.key,
    this.isVisible = true,
    required this.child,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !isVisible,
      child: AnimatedSlide(
        duration: Durations.medium1,
        curve: Easing.standard,
        offset: isVisible ? Offset.zero : const Offset(0, 1),
        child: AnimatedOpacity(
          duration: Durations.short4,
          curve: Easing.standard,
          opacity: isVisible ? 1 : 0,
          child: FloatingPill(
            color: color,
            child: Padding(
              padding: const EdgeInsets.all(SensusSpacing.xs),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
