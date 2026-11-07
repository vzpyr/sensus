import 'package:flutter/material.dart';

import '../../theme/sensus_tokens.dart';

class EditorContentWidth extends StatelessWidget {
  final Widget child;

  const EditorContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: SensusBreakpoints.compactMaxWidth,
        ),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
