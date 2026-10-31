import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/sensus_tokens.dart';

/// Content colors available for drawing strokes and canvas.
abstract final class NoteDrawingColors {
  static const Color canvasBackground = Color(0xFFFFFFFF);

  static const List<Color> palette = [
    Color(0xFF000000),
    Color(0xFF2196F3),
    Color(0xFFF44336),
    Color(0xFF4CAF50),
    Color(0xFFFFC107),
    Color(0xFF9C27B0),
  ];
}

class NoteDrawingStroke {
  final List<double> points;
  final int colorValue;
  final double strokeWidth;

  const NoteDrawingStroke({
    required this.points,
    required this.colorValue,
    required this.strokeWidth,
  });

  NoteDrawingStroke copyWith({
    List<double>? points,
    int? colorValue,
    double? strokeWidth,
  }) {
    return NoteDrawingStroke(
      points: points ?? this.points,
      colorValue: colorValue ?? this.colorValue,
      strokeWidth: strokeWidth ?? this.strokeWidth,
    );
  }

  Map<String, dynamic> toJson() => {
    'points': points,
    'colorValue': colorValue,
    'strokeWidth': strokeWidth,
  };

  factory NoteDrawingStroke.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List<dynamic>? ?? [];
    return NoteDrawingStroke(
      points: rawPoints.map((p) => (p as num).toDouble()).toList(),
      colorValue: json['colorValue'] as int? ?? 0xFF000000,
      strokeWidth: (json["strokeWidth"] as num?)?.toDouble() ?? SensusStroke.heavy,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteDrawingStroke &&
          colorValue == other.colorValue &&
          strokeWidth == other.strokeWidth &&
          listEquals(points, other.points);

  @override
  int get hashCode =>
      Object.hash(colorValue, strokeWidth, Object.hashAll(points));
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
