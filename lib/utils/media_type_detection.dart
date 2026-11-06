import 'dart:typed_data';

import 'package:mime/mime.dart';

const String unknownMimeType = 'application/octet-stream';

const Map<String, String> _mimeByExtension = {
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'gif': 'image/gif',
  'webp': 'image/webp',
  'bmp': 'image/bmp',
  'svg': 'image/svg+xml',
  'ico': 'image/x-icon',
  'tif': 'image/tiff',
  'tiff': 'image/tiff',
  'heic': 'image/heic',
  'heif': 'image/heif',
  'avif': 'image/avif',
  'wbmp': 'image/vnd.wap.wbmp',
  'mp3': 'audio/mpeg',
  'm4a': 'audio/mp4',
  'aac': 'audio/aac',
  'wav': 'audio/wav',
  'ogg': 'audio/ogg',
  'oga': 'audio/ogg',
  'opus': 'audio/opus',
  'flac': 'audio/flac',
  'weba': 'audio/webm',
  'mid': 'audio/midi',
  'midi': 'audio/midi',
  'mp4': 'video/mp4',
  'm4v': 'video/mp4',
  'mov': 'video/quicktime',
  'webm': 'video/webm',
  'mkv': 'video/x-matroska',
  'avi': 'video/x-msvideo',
  '3gp': 'video/3gpp',
  'ts': 'video/mp2t',
};

const Map<String, String> _canonicalExtensionByMime = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/gif': 'gif',
  'image/webp': 'webp',
  'image/bmp': 'bmp',
  'image/svg+xml': 'svg',
  'image/tiff': 'tiff',
  'image/heic': 'heic',
  'image/heif': 'heif',
  'image/avif': 'avif',
  'audio/mpeg': 'mp3',
  'audio/mp4': 'm4a',
  'audio/aac': 'm4a',
  'audio/x-hx-aac-adts': 'm4a',
  'audio/wav': 'wav',
  'audio/x-wav': 'wav',
  'audio/ogg': 'ogg',
  'application/ogg': 'ogg',
  'audio/flac': 'flac',
  'audio/opus': 'opus',
  'video/mp4': 'mp4',
  'video/quicktime': 'mov',
  'video/webm': 'webm',
  'video/x-matroska': 'mkv',
  'video/x-msvideo': 'avi',
  'video/3gpp': '3gp',
  'application/pdf': 'pdf',
  'application/zip': 'zip',
  'application/json': 'json',
  'text/plain': 'txt',
};

class _MagicSignature {
  final List<int> prefix;
  final int? offset;
  final String mimeType;

  const _MagicSignature(this.prefix, this.mimeType, {this.offset});
}

const List<_MagicSignature> _magicSignatures = [
  _MagicSignature([
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ], 'image/png'),
  _MagicSignature([0xFF, 0xD8, 0xFF], 'image/jpeg'),
  _MagicSignature([0x47, 0x49, 0x46, 0x38], 'image/gif'),
  _MagicSignature([0x49, 0x44, 0x33], 'audio/mpeg'),
  _MagicSignature([0x4F, 0x67, 0x67, 0x53], 'audio/ogg'),
  _MagicSignature([0x66, 0x4C, 0x61, 0x43], 'audio/flac'),
  _MagicSignature([0x1A, 0x45, 0xDF, 0xA3], 'video/webm'),
  _MagicSignature([0x52, 0x49, 0x46, 0x46], 'audio/wav', offset: 8),
];

bool _isBmpBytes(Uint8List bytes) {
  if (bytes.length < 8) return false;
  if (bytes[0] != 0x42 || bytes[1] != 0x4D) return false;
  return bytes[6] == 0 && bytes[7] == 0;
}

bool _hasPrefix(Uint8List bytes, List<int> prefix, int offset) {
  if (bytes.length < offset + prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[offset + i] != prefix[i]) return false;
  }
  return true;
}

String? _matchRiffContainer(Uint8List bytes) {
  if (!_hasPrefix(bytes, const [0x52, 0x49, 0x46, 0x46], 0)) return null;
  if (bytes.length < 12) return null;
  return switch (String.fromCharCodes(bytes.sublist(8, 12))) {
    'WAVE' => 'audio/wav',
    'WEBP' => 'image/webp',
    'AVI ' => 'video/x-msvideo',
    _ => null,
  };
}

String? _matchIsoContainer(Uint8List bytes) {
  if (bytes.length < 12) return null;
  if (String.fromCharCodes(bytes.sublist(4, 8)) != 'ftyp') return null;
  final brand = String.fromCharCodes(bytes.sublist(8, 12)).toLowerCase();
  if (brand.contains('m4a')) return 'audio/mp4';
  if (brand.contains('avi')) return 'video/x-msvideo';
  if (brand.contains('3gp')) return 'video/3gpp';
  if (brand.contains('avif')) return 'image/avif';
  if (brand.contains('heic') ||
      brand.contains('heif') ||
      brand.contains('mif1')) {
    return 'image/heic';
  }
  if (brand.contains('qt')) return 'video/quicktime';
  if (brand.contains('mp') ||
      brand.contains('isom') ||
      brand.contains('avc1') ||
      brand.contains('m4v')) {
    return 'video/mp4';
  }
  return null;
}

String? detectMimeTypeFromBytes(Uint8List bytes) {
  if (bytes.isEmpty) return null;
  if (_isBmpBytes(bytes)) return 'image/bmp';
  for (final signature in _magicSignatures) {
    if (_hasPrefix(bytes, signature.prefix, signature.offset ?? 0)) {
      return signature.mimeType;
    }
  }
  return _matchRiffContainer(bytes) ?? _matchIsoContainer(bytes);
}

String? detectImageMime(Uint8List bytes) {
  final mime = detectMimeTypeFromBytes(bytes);
  return mime != null && mime.startsWith('image/') ? mime : null;
}

String detectMimeType({String? name, Uint8List? bytes, String? data}) {
  if (data != null && data.startsWith('data:')) {
    final semi = data.indexOf(';');
    if (semi > 5) return data.substring(5, semi).toLowerCase();
  }

  if (bytes != null && bytes.isNotEmpty) {
    final sniffed = detectMimeTypeFromBytes(bytes);
    if (sniffed != null) return sniffed;
  }

  final trimmedName = name?.trim() ?? '';
  if (trimmedName.isNotEmpty) {
    final dot = trimmedName.lastIndexOf('.');
    if (dot >= 0 && dot < trimmedName.length - 1) {
      final ext = trimmedName.substring(dot + 1).toLowerCase();
      final override = _mimeByExtension[ext];
      if (override != null) return override;
      final lookup = lookupMimeType(trimmedName);
      if (lookup != null) return lookup;
    }
  }

  return unknownMimeType;
}

String extensionForMime(String mimeType) {
  return _canonicalExtensionByMime[mimeType.toLowerCase()] ?? '';
}

String extensionFallbackForMime(
  String mimeType, {
  required bool isAudio,
  required bool isImage,
}) {
  final ext = extensionForMime(mimeType);
  if (ext.isNotEmpty) return ext;
  if (isAudio) return 'm4a';
  if (isImage) return 'png';
  return 'bin';
}
