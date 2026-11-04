import 'package:flutter/material.dart';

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
