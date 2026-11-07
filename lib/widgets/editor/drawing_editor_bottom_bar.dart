import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/sensus_tokens.dart';

class DrawingEditorBottomBar extends StatelessWidget {
  final DrawingToolType activeTool;
  final int selectedColorValue;
  final Map<DrawingToolType, double> toolSizes;
  final ValueChanged<DrawingToolType> onToolSelected;
  final ValueChanged<int> onColorSelected;
  final ValueChanged<double> onStrokeSizeSelected;

  const DrawingEditorBottomBar({
    super.key,
    required this.activeTool,
    required this.selectedColorValue,
    required this.toolSizes,
    required this.onToolSelected,
    required this.onColorSelected,
    required this.onStrokeSizeSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: SensusSpacing.md,
        vertical: SensusSpacing.sm,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (activeTool != DrawingToolType.eraser &&
                activeTool != DrawingToolType.lasso)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: SensusSpacing.sm),
                child: Row(
                  children: [
                    for (final color in NoteDrawingColors.palette)
                      GestureDetector(
                        onTap: () => onColorSelected(color.toARGB32()),
                        child: Container(
                          width: SensusSpacing.xxl,
                          height: SensusSpacing.xxl,
                          margin: const EdgeInsets.all(SensusSpacing.xs),
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedColorValue == color.toARGB32()
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: const Icon(Icons.gesture_rounded),
                  tooltip: 'Fountain pen',
                  isSelected: activeTool == DrawingToolType.fountainPen,
                  onPressed: () => onToolSelected(DrawingToolType.fountainPen),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_rounded),
                  tooltip: 'Ballpoint pen',
                  isSelected: activeTool == DrawingToolType.staticPen,
                  onPressed: () => onToolSelected(DrawingToolType.staticPen),
                ),
                IconButton(
                  icon: const Icon(Icons.brush_rounded),
                  tooltip: 'Marker',
                  isSelected: activeTool == DrawingToolType.marker,
                  onPressed: () => onToolSelected(DrawingToolType.marker),
                ),
                IconButton(
                  icon: const Icon(Icons.auto_fix_normal_rounded),
                  tooltip: 'Eraser',
                  isSelected: activeTool == DrawingToolType.eraser,
                  onPressed: () => onToolSelected(DrawingToolType.eraser),
                ),
                IconButton(
                  icon: const Icon(Icons.highlight_alt_rounded),
                  tooltip: 'Lasso',
                  isSelected: activeTool == DrawingToolType.lasso,
                  onPressed: () => onToolSelected(DrawingToolType.lasso),
                ),
                PopupMenuButton<double>(
                  icon: const Icon(Icons.line_weight_rounded),
                  tooltip: 'Stroke size',
                  onSelected: onStrokeSizeSelected,
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 2.0, child: Text('Fine (2 dp)')),
                    const PopupMenuItem(
                      value: 4.0,
                      child: Text('Medium (4 dp)'),
                    ),
                    const PopupMenuItem(
                      value: 8.0,
                      child: Text('Thick (8 dp)'),
                    ),
                    const PopupMenuItem(
                      value: 16.0,
                      child: Text('Heavy (16 dp)'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
