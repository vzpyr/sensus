import 'package:flutter/material.dart';

import '../theme/sensus_layout.dart';

class EditorContentWidth extends StatelessWidget {
  final Widget child;

  const EditorContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: SensusLayout.editorMaxWidth,
        ),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
