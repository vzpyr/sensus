import 'dart:typed_data';

class ClipboardPastedFile {
  final String? name;
  final String? mimeType;
  final Uint8List bytes;

  const ClipboardPastedFile({required this.bytes, this.name, this.mimeType});
}

abstract class ClipboardPastePayload {
  String? get text;
  bool get hasFiles;
  Future<List<ClipboardPastedFile>> get files;
}
