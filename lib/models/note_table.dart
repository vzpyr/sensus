import 'package:flutter/foundation.dart';

class NoteTable {
  final String id;
  final List<String> headers;
  final List<List<String>> rows;

  const NoteTable({
    required this.id,
    required this.headers,
    required this.rows,
  });

  NoteTable copyWith({
    String? id,
    List<String>? headers,
    List<List<String>>? rows,
  }) {
    return NoteTable(
      id: id ?? this.id,
      headers: headers ?? this.headers,
      rows: rows ?? this.rows,
    );
  }

  NoteTable addRow() {
    final newRows = rows.map((r) => List<String>.from(r)).toList()
      ..add(List<String>.filled(headers.length, ''));
    return copyWith(rows: newRows);
  }

  NoteTable deleteRow(int index) {
    if (rows.length <= 1 || index < 0 || index >= rows.length) return this;
    final newRows = rows.map((r) => List<String>.from(r)).toList()
      ..removeAt(index);
    return copyWith(rows: newRows);
  }

  NoteTable addColumn([String? name]) {
    final colName = name ?? '';
    final newHeaders = List<String>.from(headers)..add(colName);
    final newRows = rows.map((r) => (List<String>.from(r)..add(''))).toList();
    return copyWith(headers: newHeaders, rows: newRows);
  }

  NoteTable deleteColumn(int index) {
    if (headers.length <= 1 || index < 0 || index >= headers.length)
      return this;
    final newHeaders = List<String>.from(headers)..removeAt(index);
    final newRows = rows.map((r) {
      final updated = List<String>.from(r);
      if (index < updated.length) {
        updated.removeAt(index);
      }
      return updated;
    }).toList();
    return copyWith(headers: newHeaders, rows: newRows);
  }

  Map<String, dynamic> toJson() => {'id': id, 'headers': headers, 'rows': rows};

  factory NoteTable.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'] as List<dynamic>? ?? [];
    final rawRows = json['rows'] as List<dynamic>? ?? [];
    return NoteTable(
      id: json['id'] as String? ?? '',
      headers: rawHeaders.map((e) => e.toString()).toList(),
      rows: rawRows
          .map((r) => (r as List<dynamic>).map((c) => c.toString()).toList())
          .toList(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! NoteTable) return false;
    if (id != other.id || !listEquals(headers, other.headers)) return false;
    if (rows.length != other.rows.length) return false;
    for (int i = 0; i < rows.length; i++) {
      if (!listEquals(rows[i], other.rows[i])) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    Object.hashAll(headers),
    Object.hashAll(rows.map(Object.hashAll)),
  );
}
