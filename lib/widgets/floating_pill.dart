import 'package:flutter/material.dart';

import '../theme/sensus_tokens.dart';

/// Shared shell for floating pill-shaped toolbars.
///
/// Centralizes the Material 3 pill decoration (elevation, shape, color, clip)
/// so every floating toolbar stays visually identical. Animation and layout
/// remain the responsibility of each toolbar.
class FloatingPill extends StatelessWidget {
  final Widget child;

  const FloatingPill({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: SensusElevation.low,
      shape: const StadiumBorder(),
      color: theme.colorScheme.surfaceContainerHighest,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
