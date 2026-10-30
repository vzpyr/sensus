import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';


import '../models/note_drawing.dart';
import '../theme/sensus_tokens.dart';

class NoteDrawingCanvas extends StatefulWidget {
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

  @override
  State<NoteDrawingCanvas> createState() => _NoteDrawingCanvasState();
}

class _NoteDrawingCanvasState extends State<NoteDrawingCanvas> {
  int _selectedColorValue = 0xFF000000;
  double _selectedStrokeWidth = SensusStroke.heavy;
  double _canvasWidth = 1.0;
  List<double>? _currentStrokePoints;

  void _undo() {
    if (widget.drawing.strokes.isEmpty) return;
    final updated = List<NoteDrawingStroke>.from(widget.drawing.strokes)
      ..removeLast();
    widget.onChanged(widget.drawing.copyWith(strokes: updated));
  }

  void _clear() {
    widget.onChanged(widget.drawing.copyWith(strokes: const []));
  }

  double _normalize(double value) => (value / _canvasWidth).clamp(0.0, 1.0);

  void _onPanStart(DragStartDetails details, double canvasWidth) {
    _canvasWidth = canvasWidth;
    setState(() {
      _currentStrokePoints = [
        _normalize(details.localPosition.dx),
        _normalize(details.localPosition.dy),
      ];
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_currentStrokePoints == null) return;
    setState(() {
      _currentStrokePoints = [
        ..._currentStrokePoints!,
        _normalize(details.localPosition.dx),
        _normalize(details.localPosition.dy),
      ];
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_currentStrokePoints == null || _currentStrokePoints!.isEmpty) {
      _currentStrokePoints = null;
      return;
    }
    final newStroke = NoteDrawingStroke(
      points: List<double>.from(_currentStrokePoints!),
      colorValue: _selectedColorValue,
      strokeWidth: _selectedStrokeWidth / _canvasWidth,
    );
    final updated = List<NoteDrawingStroke>.from(widget.drawing.strokes)
      ..add(newStroke);
    setState(() {
      _currentStrokePoints = null;
    });
    widget.onChanged(widget.drawing.copyWith(strokes: updated));
  }

  Widget _buildColorDot(Color color) {
    final isSelected = _selectedColorValue == color.toARGB32();
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedColorValue = color.toARGB32();
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: SensusSpacing.xs),
        width: SensusMetrics.canvasSwatchSize,
        height: SensusMetrics.canvasSwatchSize,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: SensusMetrics.swatchBorderSelected,
                )
              : Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: SensusMetrics.swatchBorder,
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final currentStrokes = List<NoteDrawingStroke>.from(widget.drawing.strokes);
    if (_currentStrokePoints != null && _currentStrokePoints!.isNotEmpty) {
      currentStrokes.add(
        NoteDrawingStroke(
          points: _currentStrokePoints!,
          colorValue: _selectedColorValue,
          strokeWidth: _selectedStrokeWidth / _canvasWidth,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SensusSpacing.sm),
      child: Card.outlined(
        color: theme.colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(SensusSpacing.md, SensusSpacing.sm, SensusSpacing.sm, SensusSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.brush_outlined,
                        size: SensusIconSizes.compact,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: SensusSpacing.sm),
                      Text(
                        'Drawing',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(
                          Icons.undo_rounded,
                          size: SensusIconSizes.compact,
                        ),
                        tooltip: 'Undo',
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.drawing.strokes.isNotEmpty
                            ? _undo
                            : null,
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.clear_all_rounded,
                          size: SensusIconSizes.compact,
                        ),
                        tooltip: 'Clear',
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.drawing.strokes.isNotEmpty
                            ? _clear
                            : null,
                      ),
                      if (widget.showDeleteAction)
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: SensusIconSizes.compact,
                          ),
                          tooltip: 'Delete drawing',
                          visualDensity: VisualDensity.compact,
                          onPressed: widget.onDeleted,
                        ),
                    ],
                  ),
                  Wrap(
                    children: [
                      _buildColorDot(Colors.black),
                      _buildColorDot(Colors.blue),
                      _buildColorDot(Colors.red),
                      _buildColorDot(Colors.green),
                      _buildColorDot(Colors.amber),
                      _buildColorDot(Colors.purple),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: SensusSpacing.hairline),
            LayoutBuilder(
              builder: (context, constraints) {
                final canvasWidth = constraints.maxWidth;
                return AspectRatio(
                  aspectRatio: 1,
                  child: ColoredBox(
                    color: Colors.white,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (details) =>
                          _onPanStart(details, canvasWidth),
                      onPanUpdate: _onPanUpdate,
                      onPanEnd: _onPanEnd,
                      child: CustomPaint(
                        painter: _DrawingCanvasPainter(strokes: currentStrokes),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class DrawingPreviewWidget extends StatelessWidget {
  final NoteDrawing drawing;
  final double maxHeight;

  const DrawingPreviewWidget({
    super.key,
    required this.drawing,
    this.maxHeight = SensusMetrics.imageAttachmentHeight,
  });

  @override
  Widget build(BuildContext context) {
    if (drawing.strokes.isEmpty) return const SizedBox.shrink();

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: SensusShapes.cardRadius,
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _DrawingCanvasPainter(
          strokes: drawing.strokes,
          fitToSize: true,
        ),
        size: Size(double.infinity, maxHeight),
      ),
    );
  }
}

class _DrawingCanvasPainter extends CustomPainter {
  final List<NoteDrawingStroke> strokes;
  final bool fitToSize;

  const _DrawingCanvasPainter({required this.strokes, this.fitToSize = false});

  @override
  void paint(Canvas canvas, Size size) {
    if (strokes.isEmpty || size.isEmpty) return;

    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);

    var scale = size.width;

    if (fitToSize) {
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

      final strokeW = (maxX - minX).clamp(0.001, double.infinity);
      final strokeH = (maxY - minY).clamp(0.001, double.infinity);
      const padding = 0.08;
      final scaleX = size.width / (strokeW + padding * 2);
      final scaleY = size.height / (strokeH + padding * 2);
      scale = scaleX < scaleY ? scaleX : scaleY;

      canvas.translate(
        (size.width - strokeW * scale) / 2 - minX * scale,
        (size.height - strokeH * scale) / 2 - minY * scale,
      );
    }

    canvas.scale(scale, scale);

    for (final stroke in strokes) {
      if (stroke.points.length < 2) continue;
      final paint = Paint()
        ..color = Color(stroke.colorValue)
        ..strokeWidth = stroke.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 2) {
        canvas.drawPoints(ui.PointMode.points, [
          Offset(stroke.points[0], stroke.points[1]),
        ], paint);
      } else {
        final path = Path();
        path.moveTo(stroke.points[0], stroke.points[1]);
        for (int i = 2; i < stroke.points.length; i += 2) {
          path.lineTo(stroke.points[i], stroke.points[i + 1]);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DrawingCanvasPainter oldDelegate) =>
      oldDelegate.fitToSize != fitToSize ||
      !listEquals(oldDelegate.strokes, strokes);
}
