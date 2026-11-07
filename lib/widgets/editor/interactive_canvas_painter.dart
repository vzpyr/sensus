import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/models.dart';

class InteractiveCanvasPainter extends CustomPainter {
  final List<NoteDrawingStroke> strokes;
  final List<Offset> activePoints;
  final DrawingToolType activeTool;
  final int activeColor;
  final double activeStrokeWidth;
  final List<Offset> lassoPolygon;
  final Rect? selectionBounds;
  final double selectionRotationAngle;
  final Color primaryColor;
  final Color surfaceColor;

  InteractiveCanvasPainter({
    required this.strokes,
    required this.activePoints,
    required this.activeTool,
    required this.activeColor,
    required this.activeStrokeWidth,
    required this.lassoPolygon,
    required this.selectionBounds,
    required this.selectionRotationAngle,
    required this.primaryColor,
    required this.surfaceColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      _drawSmoothStroke(canvas, stroke);
    }

    if (activePoints.length >= 2 &&
        activeTool != DrawingToolType.lasso &&
        activeTool != DrawingToolType.eraser) {
      final flat = <double>[];
      for (final p in activePoints) {
        flat.add(p.dx);
        flat.add(p.dy);
      }
      final activeStroke = NoteDrawingStroke(
        points: flat,
        colorValue: activeTool == DrawingToolType.marker
            ? Color(activeColor).withAlpha(90).toARGB32()
            : activeColor,
        strokeWidth: activeStrokeWidth,
        tool: activeTool,
      );
      _drawSmoothStroke(canvas, activeStroke);
    }

    if (lassoPolygon.length > 1) {
      final lassoPaint = Paint()
        ..color = primaryColor
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(lassoPolygon.first.dx, lassoPolygon.first.dy);
      for (int i = 1; i < lassoPolygon.length; i++) {
        path.lineTo(lassoPolygon[i].dx, lassoPolygon[i].dy);
      }
      canvas.drawPath(path, lassoPaint);
    }

    if (selectionBounds != null) {
      canvas.save();
      canvas.translate(selectionBounds!.center.dx, selectionBounds!.center.dy);
      canvas.rotate(selectionRotationAngle);
      canvas.translate(
        -selectionBounds!.center.dx,
        -selectionBounds!.center.dy,
      );
      _drawDashedSelectionBox(canvas, selectionBounds!);
      canvas.restore();
    }
  }

  void _drawDashedSelectionBox(Canvas canvas, Rect b) {
    final dashPaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    _drawDashedLine(canvas, b.topLeft, b.topRight, dashPaint);
    _drawDashedLine(canvas, b.topRight, b.bottomRight, dashPaint);
    _drawDashedLine(canvas, b.bottomRight, b.bottomLeft, dashPaint);
    _drawDashedLine(canvas, b.bottomLeft, b.topLeft, dashPaint);

    final handleFill = Paint()..color = surfaceColor;
    final handleBorder = Paint()
      ..color = primaryColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const r = 6.0;
    for (final corner in [b.topLeft, b.topRight, b.bottomLeft, b.bottomRight]) {
      canvas.drawCircle(corner, r, handleFill);
      canvas.drawCircle(corner, r, handleBorder);
    }

    final topCenter = Offset(b.center.dx, b.top);
    final rotCenter = Offset(b.center.dx, b.top - 32);
    canvas.drawLine(topCenter, rotCenter, dashPaint);
    canvas.drawCircle(rotCenter, 7.0, handleFill);
    canvas.drawCircle(rotCenter, 7.0, handleBorder);
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const dashLength = 6.0;
    const dashSpace = 4.0;
    final totalDist = (p2 - p1).distance;
    final direction = (p2 - p1) / totalDist;
    double walked = 0.0;

    while (walked < totalDist) {
      final start = p1 + direction * walked;
      final endWalk = (walked + dashLength).clamp(0.0, totalDist);
      final end = p1 + direction * endWalk;
      canvas.drawLine(start, end, paint);
      walked += dashLength + dashSpace;
    }
  }

  void _drawSmoothStroke(Canvas canvas, NoteDrawingStroke stroke) {
    if (stroke.points.length < 2) return;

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
      return;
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
            (stroke.strokeWidth * (1.3 - (dist / 16.0).clamp(0.0, 0.9))).clamp(
              stroke.strokeWidth * 0.4,
              stroke.strokeWidth * 1.3,
            );
        curW = curW * 0.6 + targetW * 0.4;

        paint.strokeWidth = curW;
        canvas.drawLine(p0, p1, paint);
      }
      return;
    }

    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = stroke.strokeWidth;
    final path = Path()..moveTo(stroke.points[0], stroke.points[1]);
    for (int i = 2; i < stroke.points.length; i += 2) {
      path.lineTo(stroke.points[i], stroke.points[i + 1]);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant InteractiveCanvasPainter oldDelegate) => true;
}
