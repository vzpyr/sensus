import 'package:flutter/foundation.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:uri_content/uri_content.dart';

import '../../utils/media_utils.dart';
export 'clipboard_paste_contract.dart';
import 'clipboard_paste_contract.dart';

Future<Uint8List?> _readClipboardFileBytes(String path) async {
  final uri = Uri.tryParse(path);
  final resolved = uri == null || uri.scheme.isEmpty ? Uri.file(path) : uri;
  return UriContent().fromOrNull(resolved);
}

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
      final bytes = await _readClipboardFileBytes(path);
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
    return ClipboardPastedFile(bytes: bytes, mimeType: detectImageMime(bytes));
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
