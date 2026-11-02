enum AttachmentType { drawing, audio, media, file, video }

class NoteAttachment {
  final String id;
  final AttachmentType type;
  final String name;
  final String blobId;
  final String mimeType;
  final int? sizeBytes;
  final int? durationMs;

  const NoteAttachment({
    required this.id,
    required this.type,
    required this.name,
    required this.blobId,
    required this.mimeType,
    this.sizeBytes,
    this.durationMs,
  });

  bool get isDrawing => type == AttachmentType.drawing;

  bool get isAudio =>
      type == AttachmentType.audio || mimeType.startsWith('audio/');

  bool get isVideo =>
      type == AttachmentType.video || mimeType.startsWith('video/');

  bool get isImage {
    if (isAudio || isVideo) return false;
    if (type == AttachmentType.drawing) return true;
    return mimeType.startsWith('image/');
  }

  bool get isFile => !isAudio && !isImage && !isDrawing && !isVideo;

  NoteAttachment copyWith({
    String? id,
    AttachmentType? type,
    String? name,
    String? blobId,
    String? mimeType,
    int? sizeBytes,
    int? durationMs,
  }) {
    return NoteAttachment(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      blobId: blobId ?? this.blobId,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      durationMs: durationMs ?? this.durationMs,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'name': name,
    'blobId': blobId,
    'mimeType': mimeType,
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
      blobId: json['blobId'] as String? ?? '',
      mimeType: json['mimeType'] as String? ?? 'application/octet-stream',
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
          blobId == other.blobId &&
          mimeType == other.mimeType &&
          sizeBytes == other.sizeBytes &&
          durationMs == other.durationMs;

  @override
  int get hashCode =>
      Object.hash(id, type, name, blobId, mimeType, sizeBytes, durationMs);
}
