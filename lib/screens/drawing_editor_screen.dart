import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/note_drawing.dart';
import '../theme/sensus_tokens.dart';

enum _TransformHandle {
  topLeft,
  topRight,
  bottomLeft,
  bottomRight,
  rotate,
  body,
}

class DrawingEditorScreen extends StatefulWidget {
  final NoteDrawing drawing;
  final ValueChanged<NoteDrawing> onSave;

  const DrawingEditorScreen({
    super.key,
    required this.drawing,
    required this.onSave,
  });

  static Future<void> open({
    required BuildContext context,
    required NoteDrawing drawing,
    required ValueChanged<NoteDrawing> onSave,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => DrawingEditorScreen(drawing: drawing, onSave: onSave),
      ),
    );
  }

  @override
  State<DrawingEditorScreen> createState() => _DrawingEditorScreenState();
}

class _DrawingEditorScreenState extends State<DrawingEditorScreen> {
  late List<NoteDrawingStroke> _strokes;
  final List<List<NoteDrawingStroke>> _undoStack = [];
  final List<List<NoteDrawingStroke>> _redoStack = [];

  DrawingToolType _activeTool = DrawingToolType.staticPen;
  int _selectedColorValue = 0xFF000000;

  final Map<DrawingToolType, double> _toolSizes = {
    DrawingToolType.fountainPen: 4.0,
    DrawingToolType.staticPen: 3.0,
    DrawingToolType.marker: 14.0,
  };

  double get _currentStrokeWidth => _toolSizes[_activeTool] ?? 3.0;

  final List<Offset> _activePoints = [];

  final List<Offset> _lassoPolygon = [];
  final Set<int> _selectedStrokeIndices = {};
  Rect? _activeSelectionBox;
  double _selectionRotationAngle = 0.0;

  _TransformHandle? _activeHandle;
  Offset? _lastPanPos;

  @override
  void initState() {
    super.initState();
    _strokes = List.from(widget.drawing.strokes);
    _normalizeStrokesToCanvas();
  }

  void _normalizeStrokesToCanvas() {
    if (_strokes.isEmpty) return;
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final stroke in _strokes) {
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

    if (maxX > 360.0 || maxY > 640.0 || minX < 0 || minY < 0) {
      final w = (maxX - minX).clamp(1.0, double.infinity);
      final h = (maxY - minY).clamp(1.0, double.infinity);
      final scale = math.min((360.0 - 24.0) / w, (640.0 - 24.0) / h);
      final offsetX = (360.0 - w * scale) / 2 - minX * scale;
      final offsetY = (640.0 - h * scale) / 2 - minY * scale;

      _strokes = _strokes.map((s) {
        final newPoints = <double>[];
        for (int i = 0; i < s.points.length; i += 2) {
          newPoints.add(s.points[i] * scale + offsetX);
          newPoints.add(s.points[i + 1] * scale + offsetY);
        }
        return s.copyWith(
          points: newPoints,
          strokeWidth: (s.strokeWidth * scale).clamp(1.0, 48.0),
        );
      }).toList();
    }
  }

  void _pushUndo() {
    _undoStack.add(List.from(_strokes));
    _redoStack.clear();
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    setState(() {
      _redoStack.add(List.from(_strokes));
      _strokes = _undoStack.removeLast();
      _selectedStrokeIndices.clear();
      _activeSelectionBox = null;
      _selectionRotationAngle = 0.0;
    });
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    setState(() {
      _undoStack.add(List.from(_strokes));
      _strokes = _redoStack.removeLast();
      _selectedStrokeIndices.clear();
      _activeSelectionBox = null;
      _selectionRotationAngle = 0.0;
    });
  }

  Rect? _computeSelectionBounds() {
    if (_selectedStrokeIndices.isEmpty) return null;
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;

    for (final idx in _selectedStrokeIndices) {
      if (idx >= _strokes.length) continue;
      final stroke = _strokes[idx];
      for (int i = 0; i < stroke.points.length; i += 2) {
        final x = stroke.points[i];
        final y = stroke.points[i + 1];
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
    if (!minX.isFinite || !minY.isFinite) return null;
    return Rect.fromLTRB(minX - 12, minY - 12, maxX + 12, maxY + 12);
  }

  _TransformHandle? _hitTestHandle(Offset pos, Rect bounds) {
    const radius = 22.0;

    final center = bounds.center;
    final cosA = math.cos(-_selectionRotationAngle);
    final sinA = math.sin(-_selectionRotationAngle);
    final dx = pos.dx - center.dx;
    final dy = pos.dy - center.dy;
    final localPos = Offset(
      dx * cosA - dy * sinA + center.dx,
      dx * sinA + dy * cosA + center.dy,
    );

    final rotHandle = Offset(bounds.center.dx, bounds.top - 32);
    if ((localPos - rotHandle).distance <= radius)
      return _TransformHandle.rotate;

    if ((localPos - bounds.topLeft).distance <= radius)
      return _TransformHandle.topLeft;
    if ((localPos - bounds.topRight).distance <= radius)
      return _TransformHandle.topRight;
    if ((localPos - bounds.bottomLeft).distance <= radius)
      return _TransformHandle.bottomLeft;
    if ((localPos - bounds.bottomRight).distance <= radius)
      return _TransformHandle.bottomRight;

    if (bounds.contains(localPos)) return _TransformHandle.body;

    return null;
  }

  Size _canvasSize = const Size(360.0, 640.0);

  void _handlePointerDown(Offset pos) {
    if (_canvasSize.isEmpty) return;
    if (pos.dx < 0 ||
        pos.dx > _canvasSize.width ||
        pos.dy < 0 ||
        pos.dy > _canvasSize.height) {
      return;
    }

    if (_activeTool == DrawingToolType.lasso) {
      if (_activeSelectionBox != null && _selectedStrokeIndices.isNotEmpty) {
        final handle = _hitTestHandle(pos, _activeSelectionBox!);
        if (handle != null) {
          _pushUndo();
          _activeHandle = handle;
          _lastPanPos = pos;
          return;
        } else {
          setState(() {
            _selectedStrokeIndices.clear();
            _activeSelectionBox = null;
            _selectionRotationAngle = 0.0;
            _activeHandle = null;
          });
          return;
        }
      }

      setState(() {
        _lassoPolygon.clear();
        _lassoPolygon.add(pos);
      });
      return;
    }

    if (_activeTool == DrawingToolType.eraser) {
      _pushUndo();
      _eraseAt(pos);
      return;
    }

    _pushUndo();
    setState(() {
      _activePoints.clear();
      _activePoints.add(pos);
    });
  }

  void _handlePointerMove(Offset pos) {
    if (_canvasSize.isEmpty) return;

    final clampedPos = Offset(
      pos.dx.clamp(0.0, _canvasSize.width),
      pos.dy.clamp(0.0, _canvasSize.height),
    );

    if (_activeTool == DrawingToolType.lasso) {
      if (_activeHandle != null && _activeSelectionBox != null) {
        _applyTransform(clampedPos);
        return;
      }
      setState(() {
        _lassoPolygon.add(clampedPos);
      });
      return;
    }

    if (_activeTool == DrawingToolType.eraser) {
      _eraseAt(clampedPos);
      return;
    }

    if (_activePoints.isNotEmpty) {
      final last = _activePoints.last;
      if ((clampedPos - last).distanceSquared < 0.5) return;
    }
    setState(() {
      _activePoints.add(clampedPos);
    });
  }

  void _handlePointerUp() {
    if (_activeTool == DrawingToolType.lasso) {
      if (_activeHandle != null) {
        _activeHandle = null;
        _lastPanPos = null;
        return;
      }
      _finalizeLasso();
      return;
    }

    if (_activeTool == DrawingToolType.eraser) {
      return;
    }

    if (_activePoints.length >= 2) {
      final flatPoints = <double>[];
      for (final pt in _activePoints) {
        flatPoints.add(pt.dx);
        flatPoints.add(pt.dy);
      }

      final newStroke = NoteDrawingStroke(
        points: flatPoints,
        colorValue: _activeTool == DrawingToolType.marker
            ? Color(_selectedColorValue).withAlpha(90).toARGB32()
            : _selectedColorValue,
        strokeWidth: _currentStrokeWidth,
        tool: _activeTool,
      );
      setState(() {
        _strokes.add(newStroke);
        _activePoints.clear();
      });
    } else {
      setState(() {
        _activePoints.clear();
      });
    }
  }

  void _applyTransform(Offset currentPos) {
    if (_lastPanPos == null || _activeSelectionBox == null) {
      return;
    }
    final bounds = _activeSelectionBox!;
    final center = bounds.center;

    if (_activeHandle == _TransformHandle.body) {
      final delta = currentPos - _lastPanPos!;
      _lastPanPos = currentPos;
      setState(() {
        _activeSelectionBox = bounds.shift(delta);
        for (final idx in _selectedStrokeIndices) {
          final stroke = _strokes[idx];
          final updated = <double>[];
          for (int i = 0; i < stroke.points.length; i += 2) {
            updated.add(stroke.points[i] + delta.dx);
            updated.add(stroke.points[i + 1] + delta.dy);
          }
          _strokes[idx] = stroke.copyWith(points: updated);
        }
      });
    } else if (_activeHandle == _TransformHandle.rotate) {
      final prevAngle = math.atan2(
        _lastPanPos!.dy - center.dy,
        _lastPanPos!.dx - center.dx,
      );
      final newAngle = math.atan2(
        currentPos.dy - center.dy,
        currentPos.dx - center.dx,
      );
      final angleDiff = newAngle - prevAngle;
      _lastPanPos = currentPos;

      final cosA = math.cos(angleDiff);
      final sinA = math.sin(angleDiff);

      setState(() {
        _selectionRotationAngle += angleDiff;
        for (final idx in _selectedStrokeIndices) {
          final stroke = _strokes[idx];
          final updated = <double>[];
          for (int i = 0; i < stroke.points.length; i += 2) {
            final px = stroke.points[i] - center.dx;
            final py = stroke.points[i + 1] - center.dy;
            final rx = px * cosA - py * sinA + center.dx;
            final ry = px * sinA + py * cosA + center.dy;
            updated.add(rx);
            updated.add(ry);
          }
          _strokes[idx] = stroke.copyWith(points: updated);
        }
      });
    } else {
      final prevDist = (_lastPanPos! - center).distance;
      final newDist = (currentPos - center).distance;
      if (prevDist <= 0.001) return;
      final scaleFactor = (newDist / prevDist).clamp(0.2, 5.0);
      _lastPanPos = currentPos;

      setState(() {
        final newHalfW = bounds.width * scaleFactor / 2;
        final newHalfH = bounds.height * scaleFactor / 2;
        _activeSelectionBox = Rect.fromCenter(
          center: center,
          width: newHalfW * 2,
          height: newHalfH * 2,
        );

        for (final idx in _selectedStrokeIndices) {
          final stroke = _strokes[idx];
          final updated = <double>[];
          for (int i = 0; i < stroke.points.length; i += 2) {
            final px = stroke.points[i] - center.dx;
            final py = stroke.points[i + 1] - center.dy;
            updated.add(px * scaleFactor + center.dx);
            updated.add(py * scaleFactor + center.dy);
          }
          _strokes[idx] = stroke.copyWith(
            points: updated,
            strokeWidth: (stroke.strokeWidth * scaleFactor).clamp(1.0, 48.0),
          );
        }
      });
    }
  }

  void _eraseAt(Offset pos) {
    const threshold = 18.0;
    final remaining = <NoteDrawingStroke>[];
    bool erased = false;

    for (final stroke in _strokes) {
      bool hit = false;
      for (int i = 0; i < stroke.points.length; i += 2) {
        final dist =
            (Offset(stroke.points[i], stroke.points[i + 1]) - pos).distance;
        if (dist <= threshold + stroke.strokeWidth / 2) {
          hit = true;
          erased = true;
          break;
        }
      }
      if (!hit) {
        remaining.add(stroke);
      }
    }

    if (erased) {
      setState(() {
        _strokes = remaining;
      });
    }
  }

  void _finalizeLasso() {
    if (_lassoPolygon.length < 3) {
      setState(() {
        _lassoPolygon.clear();
        _selectedStrokeIndices.clear();
      });
      return;
    }

    final path = Path()..moveTo(_lassoPolygon.first.dx, _lassoPolygon.first.dy);
    for (int i = 1; i < _lassoPolygon.length; i++) {
      path.lineTo(_lassoPolygon[i].dx, _lassoPolygon[i].dy);
    }
    path.close();

    final selected = <int>{};
    for (int s = 0; s < _strokes.length; s++) {
      final stroke = _strokes[s];
      for (int i = 0; i < stroke.points.length; i += 2) {
        if (path.contains(Offset(stroke.points[i], stroke.points[i + 1]))) {
          selected.add(s);
          break;
        }
      }
    }

    setState(() {
      _lassoPolygon.clear();
      _selectedStrokeIndices.clear();
      _selectedStrokeIndices.addAll(selected);
      _activeSelectionBox = _computeSelectionBounds();
      _selectionRotationAngle = 0.0;
    });
  }

  void _deleteSelectedStrokes() {
    if (_selectedStrokeIndices.isEmpty) return;
    _pushUndo();
    setState(() {
      final nextStrokes = <NoteDrawingStroke>[];
      for (int i = 0; i < _strokes.length; i++) {
        if (!_selectedStrokeIndices.contains(i)) {
          nextStrokes.add(_strokes[i]);
        }
      }
      _strokes = nextStrokes;
      _selectedStrokeIndices.clear();
      _activeSelectionBox = null;
    });
  }

  void _saveAndClose() {
    widget.onSave(widget.drawing.copyWith(strokes: _strokes));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectionBounds = _activeSelectionBox;

    return Scaffold(
      backgroundColor: NoteDrawingColors.canvasBackground,
      appBar: AppBar(
        title: const Text('Drawing'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: _saveAndClose,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo_rounded),
            tooltip: 'Undo',
            onPressed: _undoStack.isNotEmpty ? _undo : null,
          ),
          IconButton(
            icon: const Icon(Icons.redo_rounded),
            tooltip: 'Redo',
            onPressed: _redoStack.isNotEmpty ? _redo : null,
          ),
          if (_selectedStrokeIndices.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'Delete selection',
              onPressed: _deleteSelectedStrokes,
            ),
          IconButton(
            icon: const Icon(Icons.check_rounded),
            tooltip: 'Done',
            onPressed: _saveAndClose,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: theme.colorScheme.surfaceContainerLowest,
              alignment: Alignment.center,
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  color: NoteDrawingColors.canvasBackground,
                  elevation: 0,
                  shape: const RoundedRectangleBorder(),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: 360.0,
                      height: 640.0,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (e) =>
                            _handlePointerDown(e.localPosition),
                        onPointerMove: (e) =>
                            _handlePointerMove(e.localPosition),
                        onPointerUp: (e) => _handlePointerUp(),
                        onPointerCancel: (e) => _handlePointerUp(),
                        child: CustomPaint(
                          painter: _InteractiveCanvasPainter(
                            strokes: _strokes,
                            activePoints: _activePoints,
                            activeTool: _activeTool,
                            activeColor: _selectedColorValue,
                            activeStrokeWidth: _currentStrokeWidth,
                            lassoPolygon: _lassoPolygon,
                            selectionBounds: selectionBounds,
                            selectionRotationAngle: _selectionRotationAngle,
                          ),
                          size: const Size(360.0, 640.0),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _buildBottomControls(theme),
        ],
      ),
    );
  }

  Widget _buildBottomControls(ThemeData theme) {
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
            if (_activeTool != DrawingToolType.eraser &&
                _activeTool != DrawingToolType.lasso)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: SensusSpacing.sm),
                child: Row(
                  children: [
                    for (final color in NoteDrawingColors.palette)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedColorValue = color.toARGB32();
                          });
                        },
                        child: Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.all(SensusSpacing.xs),
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _selectedColorValue == color.toARGB32()
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                              width: _selectedColorValue == color.toARGB32()
                                  ? 2.5
                                  : 1,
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
                  tooltip: 'Dynamic pen',
                  isSelected: _activeTool == DrawingToolType.fountainPen,
                  onPressed: () {
                    setState(() {
                      _activeTool = DrawingToolType.fountainPen;
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.edit_rounded),
                  tooltip: 'Static pen',
                  isSelected: _activeTool == DrawingToolType.staticPen,
                  onPressed: () {
                    setState(() {
                      _activeTool = DrawingToolType.staticPen;
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.brush_rounded),
                  tooltip: 'Marker',
                  isSelected: _activeTool == DrawingToolType.marker,
                  onPressed: () {
                    setState(() {
                      _activeTool = DrawingToolType.marker;
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.auto_fix_normal_rounded),
                  tooltip: 'Eraser',
                  isSelected: _activeTool == DrawingToolType.eraser,
                  onPressed: () {
                    setState(() {
                      _activeTool = DrawingToolType.eraser;
                      _selectedStrokeIndices.clear();
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.highlight_alt_rounded),
                  tooltip: 'Lasso selector',
                  isSelected: _activeTool == DrawingToolType.lasso,
                  onPressed: () {
                    setState(() {
                      _activeTool = DrawingToolType.lasso;
                    });
                  },
                ),
                PopupMenuButton<double>(
                  icon: const Icon(Icons.line_weight_rounded),
                  tooltip: 'Stroke size',
                  onSelected: (size) {
                    setState(() {
                      _toolSizes[_activeTool] = size;
                    });
                  },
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

class _InteractiveCanvasPainter extends CustomPainter {
  final List<NoteDrawingStroke> strokes;
  final List<Offset> activePoints;
  final DrawingToolType activeTool;
  final int activeColor;
  final double activeStrokeWidth;
  final List<Offset> lassoPolygon;
  final Rect? selectionBounds;
  final double selectionRotationAngle;

  _InteractiveCanvasPainter({
    required this.strokes,
    required this.activePoints,
    required this.activeTool,
    required this.activeColor,
    required this.activeStrokeWidth,
    required this.lassoPolygon,
    required this.selectionBounds,
    required this.selectionRotationAngle,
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
        ..color = Colors.blueAccent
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
      ..color = Colors.blueAccent
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    _drawDashedLine(canvas, b.topLeft, b.topRight, dashPaint);
    _drawDashedLine(canvas, b.topRight, b.bottomRight, dashPaint);
    _drawDashedLine(canvas, b.bottomRight, b.bottomLeft, dashPaint);
    _drawDashedLine(canvas, b.bottomLeft, b.topLeft, dashPaint);

    final handleFill = Paint()..color = Colors.white;
    final handleBorder = Paint()
      ..color = Colors.blueAccent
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
  bool shouldRepaint(covariant _InteractiveCanvasPainter oldDelegate) => true;
}
