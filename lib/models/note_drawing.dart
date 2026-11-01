import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

enum DrawingToolType { fountainPen, staticPen, marker, eraser, lasso }

abstract final class NoteDrawingColors {
  static const Color canvasBackground = Color(0xFFFFFFFF);

  static const List<Color> palette = [
    Color(0xFF000000),
    Color(0xFF5F6368),
    Color(0xFF1A73E8),
    Color(0xFF12B5CB),
    Color(0xFF188038),
    Color(0xFFF9AB00),
    Color(0xFFE37400),
    Color(0xFFD93025),
    Color(0xFFA142F4),
    Color(0xFFE52592),
  ];
}

class NoteDrawingStroke {
  final List<double> points;
  final int colorValue;
  final double strokeWidth;
  final DrawingToolType tool;

  const NoteDrawingStroke({
    required this.points,
    required this.colorValue,
    required this.strokeWidth,
    this.tool = DrawingToolType.staticPen,
  });

  NoteDrawingStroke copyWith({
    List<double>? points,
    int? colorValue,
    double? strokeWidth,
    DrawingToolType? tool,
  }) {
    return NoteDrawingStroke(
      points: points ?? this.points,
      colorValue: colorValue ?? this.colorValue,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      tool: tool ?? this.tool,
    );
  }

  Map<String, dynamic> toJson() => {
    'points': points,
    'colorValue': colorValue,
    'strokeWidth': strokeWidth,
    'tool': tool.name,
  };

  factory NoteDrawingStroke.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List<dynamic>? ?? [];
    final toolStr = json['tool'] as String?;
    final tool = DrawingToolType.values.firstWhere(
      (t) => t.name == toolStr,
      orElse: () => DrawingToolType.staticPen,
    );
    return NoteDrawingStroke(
      points: rawPoints.map((p) => (p as num).toDouble()).toList(),
      colorValue: json['colorValue'] as int? ?? 0xFF000000,
      strokeWidth: (json["strokeWidth"] as num?)?.toDouble() ?? 3,
      tool: tool,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteDrawingStroke &&
          colorValue == other.colorValue &&
          strokeWidth == other.strokeWidth &&
          tool == other.tool &&
          listEquals(points, other.points);

  @override
  int get hashCode =>
      Object.hash(colorValue, strokeWidth, tool, Object.hashAll(points));
}

class NoteDrawing {
  final String id;
  final List<NoteDrawingStroke> strokes;

  const NoteDrawing({required this.id, required this.strokes});

  NoteDrawing copyWith({String? id, List<NoteDrawingStroke>? strokes}) {
    return NoteDrawing(id: id ?? this.id, strokes: strokes ?? this.strokes);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'strokes': strokes.map((s) => s.toJson()).toList(),
  };

  factory NoteDrawing.fromJson(Map<String, dynamic> json) {
    final rawStrokes = json['strokes'] as List<dynamic>? ?? [];
    return NoteDrawing(
      id: json['id'] as String? ?? '',
      strokes: rawStrokes
          .map((s) => NoteDrawingStroke.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteDrawing &&
          id == other.id &&
          listEquals(strokes, other.strokes);

  @override
  int get hashCode => Object.hash(id, Object.hashAll(strokes));
}
