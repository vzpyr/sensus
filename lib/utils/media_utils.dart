import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/note_attachment.dart';
import '../models/note_block.dart';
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

bool _hasBytesPrefix(Uint8List bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}

bool hasImageMagicBytes(Uint8List bytes) {
  if (bytes.isEmpty) return false;
  // PNG: 89 50 4E 47 0D 0A 1A 0A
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
  // JPEG: FF D8 FF
  if (_hasBytesPrefix(bytes, const [0xFF, 0xD8, 0xFF])) return true;
  // GIF: GIF8
  if (_hasBytesPrefix(bytes, const [0x47, 0x49, 0x46, 0x38])) return true;
  // WEBP: RIFF....WEBP
  if (bytes.length >= 12 &&
      _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return true;
  }
  // BMP: BM (42 4D)
  if (_hasBytesPrefix(bytes, const [0x42, 0x4D])) return true;
  return false;
}

bool hasAudioMagicBytes(Uint8List bytes) {
  if (bytes.isEmpty) return false;
  // ID3 tag for MP3
  if (_hasBytesPrefix(bytes, const [0x49, 0x44, 0x33])) return true;
  // MP3 frame sync word: 11 set bits (0xFF followed by 0xFB, 0xF3, 0xF2, 0xE3, etc.)
  if (bytes.length >= 2 && bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0) {
    return true;
  }
  // OGG: OggS (4F 67 67 53)
  if (_hasBytesPrefix(bytes, const [0x4F, 0x67, 0x67, 0x53])) return true;
  // FLAC: fLaC (66 4C 61 43)
  if (_hasBytesPrefix(bytes, const [0x66, 0x4C, 0x61, 0x43])) return true;
  // WAV: RIFF....WAVE
  if (bytes.length >= 12 &&
      _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WAVE') {
    return true;
  }
  // MP4 / M4A: ....ftypM4A  or ....ftypisom or ....ftypmp42
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp') {
    final brand = String.fromCharCodes(bytes.sublist(8, 12)).toLowerCase();
    if (brand.contains('m4a') ||
        brand.contains('mp4') ||
        brand.contains('isom')) {
      return true;
    }
  }
  return false;
}

String _extensionOf(String? name) {
  if (name == null || name.isEmpty) return '';
  final dot = name.lastIndexOf('.');
  return dot != -1 ? name.substring(dot + 1).toLowerCase() : '';
}

bool isAudioMedia({
  String? name,
  String? mimeType,
  String? data,
  Uint8List? bytes,
}) {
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
  return !isAudioMedia(
        name: name,
        mimeType: mimeType,
        data: data,
        bytes: bytes,
      ) &&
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
    if (_hasBytesPrefix(bytes, const [0x47, 0x49, 0x46, 0x38]))
      return 'image/gif';
    if (bytes.length >= 12 &&
        _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    if (_hasBytesPrefix(bytes, const [0x42, 0x4D])) return 'image/bmp';
    if (_hasBytesPrefix(bytes, const [0x49, 0x44, 0x33])) return 'audio/mpeg';
    if (_hasBytesPrefix(bytes, const [0x4F, 0x67, 0x67, 0x53]))
      return 'audio/ogg';
    if (_hasBytesPrefix(bytes, const [0x66, 0x4C, 0x61, 0x43]))
      return 'audio/flac';
    if (bytes.length >= 12 &&
        _hasBytesPrefix(bytes, const [0x52, 0x49, 0x46, 0x46]) &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WAVE') {
      return 'audio/wav';
    }
  }

  return 'application/octet-stream';
}

Future<NoteBlock> buildMediaBlock({
  required String name,
  required Uint8List bytes,
  String? mimeType,
}) async {
  final resolvedMime = mimeType != null && mimeType.isNotEmpty
      ? mimeType
      : detectMimeType(name: name, bytes: bytes);

  if (isAudioMedia(name: name, mimeType: resolvedMime, bytes: bytes)) {
    return buildAudioBlock(name: name, bytes: bytes, mimeType: resolvedMime);
  }

  if (isImageMedia(name: name, mimeType: resolvedMime, bytes: bytes)) {
    return buildImageBlock(name: name, bytes: bytes, mimeType: resolvedMime);
  }

  return buildFileBlock(name: name, bytes: bytes, mimeType: resolvedMime);
}

NoteBlock buildAudioBlock({
  required String name,
  required Uint8List bytes,
  String? mimeType,
  int? durationMs,
}) {
  final effectiveMime = mimeType != null && mimeType.isNotEmpty
      ? mimeType
      : detectMimeType(name: name, bytes: bytes);
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: AttachmentType.audio,
      name: name,
      data: 'data:$effectiveMime;base64,${base64Encode(bytes)}',
      sizeBytes: bytes.length,
      durationMs: durationMs,
    ),
  );
}

Future<NoteBlock> buildImageBlock({
  required String name,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final prepared = await prepareImageBytes(bytes);
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: AttachmentType.media,
      name: name,
      data: 'data:$mimeType;base64,${base64Encode(prepared)}',
      sizeBytes: prepared.length,
    ),
  );
}

NoteBlock buildFileBlock({
  required String name,
  required Uint8List bytes,
  String? mimeType,
}) {
  final effectiveMime = mimeType != null && mimeType.isNotEmpty
      ? mimeType
      : detectMimeType(name: name, bytes: bytes);
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: AttachmentType.file,
      name: name,
      data: 'data:$effectiveMime;base64,${base64Encode(bytes)}',
      sizeBytes: bytes.length,
    ),
  );
}

IconData fileIconForName(String name) {
  final ext = _extensionOf(name);
  return switch (ext) {
    // PDF document
    'pdf' => Icons.picture_as_pdf_outlined,

    // Archives & compressed packages
    'zip' ||
    'rar' ||
    '7z' ||
    'tar' ||
    'gz' ||
    'bz2' ||
    'xz' ||
    'iso' => Icons.folder_zip_outlined,

    // Video media
    'mp4' ||
    'mkv' ||
    'mov' ||
    'webm' ||
    'avi' ||
    'wmv' ||
    'flv' ||
    'm4v' ||
    '3gp' => Icons.video_file_outlined,

    // Audio media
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

    // Images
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

    // Spreadsheets & tabular data
    'csv' ||
    'tsv' ||
    'xls' ||
    'xlsx' ||
    'ods' => Icons.table_chart_outlined,

    // Presentations
    'ppt' ||
    'pptx' ||
    'odp' ||
    'key' => Icons.slideshow_outlined,

    // Text & word processing documents
    'doc' ||
    'docx' ||
    'odt' ||
    'rtf' ||
    'txt' ||
    'md' ||
    'log' => Icons.description_outlined,

    // Source code & configuration data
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

    // App installers & packages
    'apk' ||
    'aab' ||
    'deb' ||
    'rpm' ||
    'dmg' ||
    'exe' ||
    'msi' => Icons.inventory_2_outlined,

    // Generic fallback for any other file
    _ => Icons.insert_drive_file_outlined,
  };
}

String formatFileSize(int bytes) {
  const kilobyte = 1024;
  if (bytes < kilobyte) return '$bytes B';
  if (bytes < kilobyte * kilobyte) {
    return '${(bytes / kilobyte).toStringAsFixed(1)} KB';
  }
  return '${(bytes / (kilobyte * kilobyte)).toStringAsFixed(1)} MB';
}

String formatDuration(int seconds) {
  const secondsPerMinute = 60;
  final m = seconds ~/ secondsPerMinute;
  final s = seconds % secondsPerMinute;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
