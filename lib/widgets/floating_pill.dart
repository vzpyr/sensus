import 'package:flutter/material.dart';

/// Shared shell for floating pill-shaped toolbars.
///
/// Centralizes the native Material 3 pill decoration so every floating
/// toolbar stays visually identical. Animation and layout remain the
/// responsibility of each toolbar.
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
