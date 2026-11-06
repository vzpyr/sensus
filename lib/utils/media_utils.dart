import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/note_attachment.dart';
import '../models/note_block.dart';
import '../services/video_playback_platform.dart';
import 'file_name_sanitizer.dart';
import 'image_utils.dart';

const _uuid = Uuid();

const _supportedImageExtensions = <String>{
  'png',
  'jpg',
  'jpeg',
  'gif',
  'webp',
  'bmp',
  'ico',
  'wbmp',
  'svg',
  'heic',
  'heif',
  'tiff',
  'tif',
};

const _supportedAudioExtensions = <String>{
  'mp3',
  'm4a',
  'aac',
  'wav',
  'ogg',
  'oga',
  'flac',
  'opus',
  'weba',
  'wma',
  'aiff',
  'aif',
  'alac',
  'mid',
  'midi',
};

const _supportedVideoExtensions = <String>{
  'mp4',
  'm4v',
  'mov',
  'webm',
  'mkv',
  'avi',
  'wmv',
  'flv',
  '3gp',
  'ts',
};

bool _hasBytesPrefix(Uint8List bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}

bool hasImageMagicBytes(Uint8List bytes) {
  if (bytes.isEmpty) return false;
  if (_hasBytesPrefix(bytes, const [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ])) {
    return true;
  }
  if (_hasBytesPrefix(bytes, const [0xFF, 0xD8, 0xFF])) return true;
  if (_hasBytesPrefix(bytes, const [0x47, 0x49, 0x46, 0x38])) return true;
  if (bytes.length >= 12 &&
      _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return true;
  }
  if (_hasBytesPrefix(bytes, const [0x42, 0x4D])) return true;
  return false;
}

bool hasAudioMagicBytes(Uint8List bytes) {
  if (bytes.isEmpty) return false;
  if (_hasBytesPrefix(bytes, const [0x49, 0x44, 0x33])) return true;
  if (bytes.length >= 2 && bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0) {
    return true;
  }
  if (_hasBytesPrefix(bytes, const [0x4F, 0x67, 0x67, 0x53])) return true;
  if (_hasBytesPrefix(bytes, const [0x66, 0x4C, 0x61, 0x43])) return true;
  if (bytes.length >= 12 &&
      _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WAVE') {
    return true;
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp') {
    final brand = String.fromCharCodes(bytes.sublist(8, 12)).toLowerCase();
    if (brand.contains('m4a')) {
      return true;
    }
  }
  return false;
}

bool hasVideoMagicBytes(Uint8List bytes) {
  if (bytes.isEmpty) return false;
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp') {
    final brand = String.fromCharCodes(bytes.sublist(8, 12)).toLowerCase();
    if (!brand.contains('m4a') &&
        (brand.contains('mp4') ||
            brand.contains('isom') ||
            brand.contains('qt') ||
            brand.contains('m4v') ||
            brand.contains('avc1') ||
            brand.contains('mp41') ||
            brand.contains('mp42'))) {
      return true;
    }
  }
  if (bytes.length >= 4 &&
      bytes[0] == 0x1A &&
      bytes[1] == 0x45 &&
      bytes[2] == 0xDF &&
      bytes[3] == 0xA3) {
    return true;
  }
  if (bytes.length >= 12 &&
      _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'AVI ') {
    return true;
  }
  if (_hasBytesPrefix(bytes, const [0x46, 0x4C, 0x56])) return true;
  return false;
}

String _extensionOf(String? name) {
  if (name == null || name.isEmpty) return '';
  final dot = name.lastIndexOf('.');
  return dot != -1 ? name.substring(dot + 1).toLowerCase() : '';
}

bool isVideoMedia({
  String? name,
  String? mimeType,
  String? data,
  Uint8List? bytes,
}) {
  if (mimeType != null && mimeType.isNotEmpty) {
    final lower = mimeType.toLowerCase();
    if (lower.startsWith('video/') ||
        lower == 'application/x-matroska' ||
        lower == 'application/mp4') {
      return true;
    }
  }
  if (data != null && data.startsWith('data:video/')) return true;
  final ext = _extensionOf(name);
  if (_supportedVideoExtensions.contains(ext)) return true;
  if (bytes != null && hasVideoMagicBytes(bytes)) return true;
  return false;
}

bool isAudioMedia({
  String? name,
  String? mimeType,
  String? data,
  Uint8List? bytes,
}) {
  if (isVideoMedia(name: name, mimeType: mimeType, data: data, bytes: bytes)) {
    return false;
  }
  if (mimeType != null && mimeType.isNotEmpty) {
    final lower = mimeType.toLowerCase();
    if (lower.startsWith('audio/') || lower == 'application/ogg') return true;
  }
  if (data != null && data.startsWith('data:audio/')) return true;
  final ext = _extensionOf(name);
  if (_supportedAudioExtensions.contains(ext)) return true;
  if (bytes != null && hasAudioMagicBytes(bytes)) return true;
  return false;
}

bool isImageMedia({
  String? name,
  String? mimeType,
  String? data,
  Uint8List? bytes,
}) {
  if (isVideoMedia(name: name, mimeType: mimeType, data: data, bytes: bytes)) {
    return false;
  }
  if (isAudioMedia(name: name, mimeType: mimeType, data: data, bytes: bytes)) {
    return false;
  }
  if (mimeType != null && mimeType.isNotEmpty) {
    final lower = mimeType.toLowerCase();
    if (lower.startsWith('image/')) return true;
  }
  if (data != null && data.startsWith('data:image/')) return true;
  final ext = _extensionOf(name);
  if (_supportedImageExtensions.contains(ext)) return true;
  if (bytes != null && hasImageMagicBytes(bytes)) return true;
  return false;
}

bool isFileMedia({
  String? name,
  String? mimeType,
  String? data,
  Uint8List? bytes,
}) {
  return !isVideoMedia(
        name: name,
        mimeType: mimeType,
        data: data,
        bytes: bytes,
      ) &&
      !isAudioMedia(name: name, mimeType: mimeType, data: data, bytes: bytes) &&
      !isImageMedia(name: name, mimeType: mimeType, data: data, bytes: bytes);
}

String detectMimeType({String? name, Uint8List? bytes, String? data}) {
  if (data != null && data.startsWith('data:')) {
    final semi = data.indexOf(';');
    if (semi > 5) return data.substring(5, semi).toLowerCase();
  }

  final ext = _extensionOf(name);
  switch (ext) {
    case 'png':
      return 'image/png';
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'gif':
      return 'image/gif';
    case 'webp':
      return 'image/webp';
    case 'bmp':
      return 'image/bmp';
    case 'svg':
      return 'image/svg+xml';
    case 'ico':
      return 'image/x-icon';
    case 'mp3':
      return 'audio/mpeg';
    case 'm4a':
      return 'audio/mp4';
    case 'aac':
      return 'audio/aac';
    case 'wav':
      return 'audio/wav';
    case 'ogg':
    case 'oga':
      return 'audio/ogg';
    case 'flac':
      return 'audio/flac';
    case 'opus':
      return 'audio/opus';
    case 'weba':
      return 'audio/webm';
    case 'mp4':
    case 'm4v':
      return 'video/mp4';
    case 'mov':
      return 'video/quicktime';
    case 'webm':
      return 'video/webm';
    case 'mkv':
      return 'video/x-matroska';
    case 'avi':
      return 'video/x-msvideo';
    case '3gp':
      return 'video/3gpp';
    case 'pdf':
      return 'application/pdf';
    case 'zip':
      return 'application/zip';
    case 'json':
      return 'application/json';
    case 'txt':
    case 'md':
      return 'text/plain';
  }

  if (bytes != null && bytes.isNotEmpty) {
    if (_hasBytesPrefix(bytes, const [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
    ])) {
      return 'image/png';
    }
    if (_hasBytesPrefix(bytes, const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
    if (_hasBytesPrefix(bytes, const [0x47, 0x49, 0x46, 0x38])) {
      return 'image/gif';
    }
    if (bytes.length >= 12 &&
        _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    if (_hasBytesPrefix(bytes, const [0x42, 0x4D])) return 'image/bmp';
    if (_hasBytesPrefix(bytes, const [0x49, 0x44, 0x33])) return 'audio/mpeg';
    if (_hasBytesPrefix(bytes, const [0x4F, 0x67, 0x67, 0x53])) {
      return 'audio/ogg';
    }
    if (_hasBytesPrefix(bytes, const [0x66, 0x4C, 0x61, 0x43])) {
      return 'audio/flac';
    }
    if (bytes.length >= 12 &&
        _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WAVE') {
      return 'audio/wav';
    }
    if (hasVideoMagicBytes(bytes)) {
      if (bytes.length >= 4 &&
          bytes[0] == 0x1A &&
          bytes[1] == 0x45 &&
          bytes[2] == 0xDF &&
          bytes[3] == 0xA3) {
        return 'video/webm';
      }
      return 'video/mp4';
    }
  }

  return 'application/octet-stream';
}

String extensionForMime(String mimeType) {
  final lower = mimeType.toLowerCase();
  return switch (lower) {
    'image/jpeg' || 'image/jpg' => 'jpg',
    'image/png' => 'png',
    'image/gif' => 'gif',
    'image/webp' => 'webp',
    'image/bmp' => 'bmp',
    'image/svg+xml' => 'svg',
    'image/tiff' => 'tiff',
    'audio/mpeg' => 'mp3',
    'audio/mp4' => 'm4a',
    'audio/aac' || 'audio/x-hx-aac-adts' => 'm4a',
    'audio/wav' || 'audio/x-wav' => 'wav',
    'audio/ogg' || 'application/ogg' => 'ogg',
    'audio/flac' => 'flac',
    'audio/opus' => 'opus',
    'video/mp4' => 'mp4',
    'video/quicktime' => 'mov',
    'video/webm' => 'webm',
    'video/x-matroska' => 'mkv',
    'video/x-msvideo' => 'avi',
    'application/pdf' => 'pdf',
    'application/zip' => 'zip',
    'application/json' => 'json',
    'text/plain' => 'txt',
    _ => '',
  };
}

Future<NoteBlock?> buildMediaBlock({
  required String name,
  required Uint8List bytes,
  required Future<String> Function(Uint8List bytes, {String? mimeType})
  storeBlob,
  String? mimeType,
  bool Function()? isCancelled,
}) async {
  if (isCancelled?.call() == true) return null;

  final resolvedMime = mimeType != null && mimeType.isNotEmpty
      ? mimeType
      : detectMimeType(name: name, bytes: bytes);

  if (isVideoMedia(name: name, mimeType: resolvedMime, bytes: bytes)) {
    return buildVideoBlock(
      name: name,
      bytes: bytes,
      storeBlob: storeBlob,
      mimeType: resolvedMime,
      isCancelled: isCancelled,
    );
  }

  if (isAudioMedia(name: name, mimeType: resolvedMime, bytes: bytes)) {
    return buildAudioBlock(
      name: name,
      bytes: bytes,
      storeBlob: storeBlob,
      mimeType: resolvedMime,
      isCancelled: isCancelled,
    );
  }

  if (isImageMedia(name: name, mimeType: resolvedMime, bytes: bytes)) {
    return buildImageBlock(
      name: name,
      bytes: bytes,
      storeBlob: storeBlob,
      mimeType: resolvedMime,
      isCancelled: isCancelled,
    );
  }

  return buildFileBlock(
    name: name,
    bytes: bytes,
    storeBlob: storeBlob,
    mimeType: resolvedMime,
    isCancelled: isCancelled,
  );
}

Future<NoteBlock?> buildVideoBlock({
  required String name,
  required Uint8List bytes,
  required Future<String> Function(Uint8List bytes, {String? mimeType})
  storeBlob,
  String? mimeType,
  int? durationMs,
  bool Function()? isCancelled,
}) async {
  if (isCancelled?.call() == true) return null;
  final effectiveMime = mimeType != null && mimeType.isNotEmpty
      ? mimeType
      : detectMimeType(name: name, bytes: bytes);
  final blobId = await storeBlob(bytes, mimeType: effectiveMime);
  if (isCancelled?.call() == true) return null;
  try {
    await extractPlatformVideoThumbnail(
      blobId: blobId,
      bytes: bytes,
      name: name,
    );
  } catch (_) {}
  if (isCancelled?.call() == true) return null;
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: AttachmentType.video,
      name: sanitizeFileName(name),
      blobId: blobId,
      mimeType: effectiveMime,
      sizeBytes: bytes.length,
      durationMs: durationMs,
    ),
  );
}

Future<NoteBlock?> buildAudioBlock({
  required String name,
  required Uint8List bytes,
  required Future<String> Function(Uint8List bytes, {String? mimeType})
  storeBlob,
  String? mimeType,
  int? durationMs,
  bool Function()? isCancelled,
}) async {
  if (isCancelled?.call() == true) return null;
  final effectiveMime = mimeType != null && mimeType.isNotEmpty
      ? mimeType
      : detectMimeType(name: name, bytes: bytes);
  final blobId = await storeBlob(bytes, mimeType: effectiveMime);
  if (isCancelled?.call() == true) return null;
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: AttachmentType.audio,
      name: sanitizeFileName(name),
      blobId: blobId,
      mimeType: effectiveMime,
      sizeBytes: bytes.length,
      durationMs: durationMs,
    ),
  );
}

Future<NoteBlock?> buildImageBlock({
  required String name,
  required Uint8List bytes,
  required Future<String> Function(Uint8List bytes, {String? mimeType})
  storeBlob,
  required String mimeType,
  bool Function()? isCancelled,
}) async {
  if (isCancelled?.call() == true) return null;
  final prepared = await prepareImageBytes(bytes);
  if (isCancelled?.call() == true) return null;
  final detected = detectMimeType(name: name, bytes: prepared);
  final effectiveMime = detected.startsWith('image/') ? detected : mimeType;
  var effectiveName = sanitizeFileName(name);
  if (effectiveMime == 'image/jpeg' &&
      !effectiveName.toLowerCase().endsWith('.jpg') &&
      !effectiveName.toLowerCase().endsWith('.jpeg')) {
    effectiveName = withExtension(effectiveName, 'jpg');
  } else if (effectiveMime == 'image/png' &&
      !effectiveName.toLowerCase().endsWith('.png')) {
    effectiveName = withExtension(effectiveName, 'png');
  }
  final blobId = await storeBlob(prepared, mimeType: effectiveMime);
  if (isCancelled?.call() == true) return null;
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: AttachmentType.media,
      name: effectiveName,
      blobId: blobId,
      mimeType: effectiveMime,
      sizeBytes: prepared.length,
    ),
  );
}

Future<NoteBlock?> buildFileBlock({
  required String name,
  required Uint8List bytes,
  required Future<String> Function(Uint8List bytes, {String? mimeType})
  storeBlob,
  String? mimeType,
  bool Function()? isCancelled,
}) async {
  if (isCancelled?.call() == true) return null;
  final effectiveMime = mimeType != null && mimeType.isNotEmpty
      ? mimeType
      : detectMimeType(name: name, bytes: bytes);
  final blobId = await storeBlob(bytes, mimeType: effectiveMime);
  if (isCancelled?.call() == true) return null;
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: AttachmentType.file,
      name: sanitizeFileName(name),
      blobId: blobId,
      mimeType: effectiveMime,
      sizeBytes: bytes.length,
    ),
  );
}

IconData fileIconForName(String name) {
  final ext = _extensionOf(name);
  return switch (ext) {
    'pdf' => Icons.picture_as_pdf_outlined,
    'zip' ||
    'rar' ||
    '7z' ||
    'tar' ||
    'gz' ||
    'bz2' ||
    'xz' ||
    'iso' => Icons.folder_zip_outlined,
    'mp4' ||
    'mkv' ||
    'mov' ||
    'webm' ||
    'avi' ||
    'wmv' ||
    'flv' ||
    'm4v' ||
    '3gp' => Icons.video_file_outlined,
    'mp3' ||
    'wav' ||
    'm4a' ||
    'aac' ||
    'ogg' ||
    'flac' ||
    'opus' ||
    'wma' ||
    'mid' ||
    'midi' => Icons.audio_file_outlined,
    'png' ||
    'jpg' ||
    'jpeg' ||
    'gif' ||
    'webp' ||
    'bmp' ||
    'svg' ||
    'ico' ||
    'tiff' ||
    'tif' ||
    'heic' ||
    'heif' ||
    'avif' => Icons.image_outlined,
    'csv' || 'tsv' || 'xls' || 'xlsx' || 'ods' => Icons.table_chart_outlined,
    'ppt' || 'pptx' || 'odp' || 'key' => Icons.slideshow_outlined,
    'doc' ||
    'docx' ||
    'odt' ||
    'rtf' ||
    'txt' ||
    'md' ||
    'log' => Icons.description_outlined,
    'json' ||
    'yaml' ||
    'yml' ||
    'xml' ||
    'dart' ||
    'js' ||
    'ts' ||
    'jsx' ||
    'tsx' ||
    'html' ||
    'css' ||
    'scss' ||
    'py' ||
    'java' ||
    'kt' ||
    'kts' ||
    'rs' ||
    'go' ||
    'c' ||
    'cpp' ||
    'h' ||
    'hpp' ||
    'cs' ||
    'swift' ||
    'rb' ||
    'php' ||
    'sh' ||
    'bash' ||
    'zsh' ||
    'sql' ||
    'toml' ||
    'ini' => Icons.code_rounded,
    'apk' ||
    'aab' ||
    'deb' ||
    'rpm' ||
    'dmg' ||
    'exe' ||
    'msi' => Icons.inventory_2_outlined,
    _ => Icons.insert_drive_file_outlined,
  };
}

String formatFileSize(int bytes) {
  const kilobyte = 1024;
  if (bytes < kilobyte) return '$bytes B';
  if (bytes < kilobyte * kilobyte) {
    return '${(bytes / kilobyte).toStringAsFixed(1)} kB';
  }
  return '${(bytes / (kilobyte * kilobyte)).toStringAsFixed(1)} MB';
}

String formatDuration(int seconds) {
  const secondsPerMinute = 60;
  const minutesPerHour = 60;
  final h = seconds ~/ (secondsPerMinute * minutesPerHour);
  final rem = seconds % (secondsPerMinute * minutesPerHour);
  final m = rem ~/ secondsPerMinute;
  final s = rem % secondsPerMinute;
  if (h > 0) {
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
