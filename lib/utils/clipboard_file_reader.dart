import 'dart:typed_data';

import 'package:uri_content/uri_content.dart';

Future<Uint8List?> readClipboardFileBytes(String path) async {
  final uri = Uri.tryParse(path);
  final resolved = uri == null || uri.scheme.isEmpty ? Uri.file(path) : uri;
  return UriContent().fromOrNull(resolved);
}
