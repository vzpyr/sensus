import '../utils/media_utils.dart';

enum AttachmentType { drawing, audio, media, file, video }

class NoteAttachment {
  final String id;
  final AttachmentType type;
  final String name;
  final String data;
  final int? sizeBytes;
  final int? durationMs;

  const NoteAttachment({
    required this.id,
    required this.type,
    required this.name,
    required this.data,
    this.sizeBytes,
    this.durationMs,
  });

  String get mimeType {
    if (data.startsWith('data:')) {
      final semicolon = data.indexOf(';');
      if (semicolon > 5) {
        return data.substring(5, semicolon).toLowerCase();
      }
    }
    return detectMimeType(name: name);
  }

  bool get isDrawing => type == AttachmentType.drawing;

  bool get isAudio {
    if (type == AttachmentType.audio) return true;
    return isAudioMedia(name: name, mimeType: mimeType, data: data);
  }

  bool get isVideo {
    if (type == AttachmentType.video) return true;
    return isVideoMedia(name: name, mimeType: mimeType, data: data);
  }

  bool get isImage {
    if (isAudio || isVideo) return false;
    if (type == AttachmentType.drawing) return true;
    return isImageMedia(name: name, mimeType: mimeType, data: data);
  }

  bool get isFile => !isAudio && !isImage && !isDrawing && !isVideo;

  NoteAttachment copyWith({
    String? id,
    AttachmentType? type,
    String? name,
    String? data,
    int? sizeBytes,
    int? durationMs,
  }) {
    return NoteAttachment(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      data: data ?? this.data,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      durationMs: durationMs ?? this.durationMs,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'name': name,
    'data': data,
    'sizeBytes': sizeBytes,
    'durationMs': durationMs,
  };

  factory NoteAttachment.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'file';
    final type = AttachmentType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => AttachmentType.file,
    );
    return NoteAttachment(
      id: json['id'] as String? ?? '',
      type: type,
      name: json['name'] as String? ?? '',
      data: json['data'] as String? ?? '',
      sizeBytes: json['sizeBytes'] as int?,
      durationMs: json['durationMs'] as int?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteAttachment &&
          id == other.id &&
          type == other.type &&
          name == other.name &&
          data == other.data &&
          sizeBytes == other.sizeBytes &&
          durationMs == other.durationMs;

  @override
  int get hashCode => Object.hash(id, type, name, data, sizeBytes, durationMs);
}
