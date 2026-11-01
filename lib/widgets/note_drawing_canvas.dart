import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/note_drawing.dart';
import '../screens/drawing_editor_screen.dart';
import '../theme/sensus_tokens.dart';

class NoteDrawingCanvas extends StatelessWidget {
  final NoteDrawing drawing;
  final ValueChanged<NoteDrawing> onChanged;
  final VoidCallback onDeleted;
  final bool showDeleteAction;

  const NoteDrawingCanvas({
    super.key,
    required this.drawing,
    required this.onChanged,
    required this.onDeleted,
    this.showDeleteAction = true,
  });

  void _openEditor(BuildContext context) {
    DrawingEditorScreen.open(
      context: context,
      drawing: drawing,
      onSave: onChanged,
    );
  }

  Rect _computeBounds() {
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;

    for (final stroke in drawing.strokes) {
      for (int i = 0; i < stroke.points.length; i += 2) {
        final x = stroke.points[i];
        final y = stroke.points[i + 1];
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }

    if (!minX.isFinite || !minY.isFinite) {
      return const Rect.fromLTWH(0, 0, 16, 9);
    }

    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasStrokes = drawing.strokes.isNotEmpty;

    double aspectRatio = 16 / 9;
    if (hasStrokes) {
      final bounds = _computeBounds();
      final w = bounds.width.clamp(1.0, double.infinity);
      final h = bounds.height.clamp(1.0, double.infinity);
      aspectRatio = (w / h).clamp(0.5, 2.5);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.xs),
      child: Card.outlined(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openEditor(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: aspectRatio,
                child: ColoredBox(
                  color: NoteDrawingColors.canvasBackground,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _BoundingBoxDrawingPainter(
                            strokes: drawing.strokes,
                          ),
                          size: Size.infinite,
                        ),
                      ),
                      if (!hasStrokes)
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.brush_outlined,
                                color: theme.colorScheme.outline,
                              ),
                              const SizedBox(height: SensusSpacing.xs),
                              Text(
                                'Tap to draw',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Positioned(
                        top: SensusSpacing.sm,
                        right: SensusSpacing.sm,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton.filledTonal(
                              icon: const Icon(Icons.edit_rounded),
                              tooltip: 'Edit drawing',
                              onPressed: () => _openEditor(context),
                            ),
                            if (showDeleteAction) ...[
                              const SizedBox(width: SensusSpacing.xs),
                              IconButton.filledTonal(
                                icon: const Icon(Icons.delete_outline_rounded),
                                tooltip: 'Delete drawing',
                                onPressed: onDeleted,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DrawingPreviewWidget extends StatelessWidget {
  final NoteDrawing drawing;

  const DrawingPreviewWidget({super.key, required this.drawing});

  Rect _computeBounds() {
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;

    for (final stroke in drawing.strokes) {
      for (int i = 0; i < stroke.points.length; i += 2) {
        final x = stroke.points[i];
        final y = stroke.points[i + 1];
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }

    if (!minX.isFinite || !minY.isFinite) {
      return const Rect.fromLTWH(0, 0, 16, 9);
    }

    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  @override
  Widget build(BuildContext context) {
    if (drawing.strokes.isEmpty) return const SizedBox.shrink();

    final bounds = _computeBounds();
    final w = bounds.width.clamp(1.0, double.infinity);
    final h = bounds.height.clamp(1.0, double.infinity);
    final aspectRatio = (w / h).clamp(0.5, 2.5);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(
          color: NoteDrawingColors.canvasBackground,
          child: CustomPaint(
            painter: _BoundingBoxDrawingPainter(strokes: drawing.strokes),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _BoundingBoxDrawingPainter extends CustomPainter {
  final List<NoteDrawingStroke> strokes;

  const _BoundingBoxDrawingPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    if (strokes.isEmpty || size.isEmpty) return;

    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;

    for (final stroke in strokes) {
      for (int i = 0; i < stroke.points.length; i += 2) {
        final x = stroke.points[i];
        final y = stroke.points[i + 1];
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }

    if (!minX.isFinite || !minY.isFinite) return;

    final strokeW = (maxX - minX).clamp(1.0, double.infinity);
    final strokeH = (maxY - minY).clamp(1.0, double.infinity);
    final scale = math.min(
      size.width / (strokeW + SensusSpacing.xl * 2),
      size.height / (strokeH + SensusSpacing.xl * 2),
    );

    canvas.translate(
      (size.width - strokeW * scale) / 2 - minX * scale,
      (size.height - strokeH * scale) / 2 - minY * scale,
    );
    canvas.scale(scale, scale);

    for (final stroke in strokes) {
      if (stroke.points.length < 2) continue;
      final paint = Paint()
        ..color = Color(stroke.colorValue)
        ..strokeCap = stroke.tool == DrawingToolType.marker
            ? StrokeCap.square
            : StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (stroke.points.length == 2) {
        paint.style = PaintingStyle.stroke;
        paint.strokeWidth = stroke.strokeWidth;
        canvas.drawPoints(ui.PointMode.points, [
          Offset(stroke.points[0], stroke.points[1]),
        ], paint);
        continue;
      }

      if (stroke.tool == DrawingToolType.fountainPen) {
        paint.style = PaintingStyle.stroke;
        paint.strokeCap = StrokeCap.round;
        paint.strokeJoin = StrokeJoin.round;

        double curW = stroke.strokeWidth;
        for (int i = 0; i < stroke.points.length - 2; i += 2) {
          final p0 = Offset(stroke.points[i], stroke.points[i + 1]);
          final p1 = Offset(stroke.points[i + 2], stroke.points[i + 3]);
          final dist = (p1 - p0).distance;
          final targetW =
              (stroke.strokeWidth * (1.3 - (dist / 16.0).clamp(0.0, 0.9)))
                  .clamp(stroke.strokeWidth * 0.4, stroke.strokeWidth * 1.3);
          curW = curW * 0.6 + targetW * 0.4;
          paint.strokeWidth = curW;
          canvas.drawLine(p0, p1, paint);
        }
        continue;
      }

      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = stroke.strokeWidth;
      final path = Path()..moveTo(stroke.points[0], stroke.points[1]);
      for (int i = 2; i < stroke.points.length; i += 2) {
        path.lineTo(stroke.points[i], stroke.points[i + 1]);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BoundingBoxDrawingPainter oldDelegate) =>
      !listEquals(oldDelegate.strokes, strokes);
}
