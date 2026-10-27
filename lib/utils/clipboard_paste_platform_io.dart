import 'package:flutter/foundation.dart';
import 'package:pasteboard/pasteboard.dart';

export 'clipboard_paste_contract.dart';
import 'clipboard_file_reader.dart';
import 'clipboard_paste_contract.dart';

void addClipboardPasteListener(void Function() listener) {}

void removeClipboardPasteListener(void Function() listener) {}

Future<ClipboardPastePayload?> readClipboardPayload() async {
  final text = await _readText();
  final files = await _readFiles();
  if (text == null && files.isEmpty) return null;
  return _NativePastePayload(text: text, files: files);
}

Future<String?> _readText() async {
  try {
    final text = await Pasteboard.text;
    return text == null || text.isEmpty ? null : text;
  } catch (error) {
    debugPrint('Clipboard text unavailable: $error');
    return null;
  }
}

Future<List<ClipboardPastedFile>> _readFiles() async {
  final result = <ClipboardPastedFile>[];

  final image = await _readImage();
  if (image != null) result.add(image);

  final paths = await _readFilePaths();
  for (final path in paths) {
    try {
      final bytes = await readClipboardFileBytes(path);
      if (bytes == null || bytes.isEmpty) continue;
      result.add(ClipboardPastedFile(bytes: bytes, name: _nameFromPath(path)));
    } catch (error) {
      debugPrint('Could not read clipboard file: $error');
    }
  }
  return result;
}

Future<ClipboardPastedFile?> _readImage() async {
  try {
    final bytes = await Pasteboard.image;
    if (bytes == null || bytes.isEmpty) return null;
    return ClipboardPastedFile(bytes: bytes, mimeType: _detectMime(bytes));
  } catch (error) {
    debugPrint('Clipboard image unavailable: $error');
    return null;
  }
}

Future<List<String>> _readFilePaths() async {
  try {
    return await Pasteboard.files();
  } catch (error) {
    debugPrint('Clipboard files unavailable: $error');
    return const [];
  }
}

String? _nameFromPath(String path) {
  final uri = Uri.tryParse(path);
  final segments = uri?.pathSegments ?? const <String>[];
  if (segments.isEmpty) return null;
  final name = Uri.decodeComponent(segments.last);
  return name.isEmpty ? null : name;
}

String _detectMime(Uint8List bytes) {
  bool startsWith(List<int> prefix) {
    if (bytes.length < prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) return false;
    }
    return true;
  }

  if (startsWith(const [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  if (startsWith(const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (startsWith(const [0x47, 0x49, 0x46])) return 'image/gif';
  if (startsWith(const [0x52, 0x49, 0x46, 0x46])) return 'image/webp';
  return 'image/png';
}

class _NativePastePayload implements ClipboardPastePayload {
  @override
  final String? text;

  final List<ClipboardPastedFile> _files;

  _NativePastePayload({
    required this.text,
    required List<ClipboardPastedFile> files,
  }) : _files = files;

  @override
  bool get hasFiles => _files.isNotEmpty;

  @override
  Future<List<ClipboardPastedFile>> get files async => _files;
}
