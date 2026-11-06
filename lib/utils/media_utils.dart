import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/note_attachment.dart';
import '../models/note_block.dart';
import '../services/video_playback_platform.dart';
import 'file_name_sanitizer.dart';
import 'image_utils.dart';
import 'media_type_detection.dart';

export 'media_type_detection.dart'
    show
        unknownMimeType,
        detectMimeType,
        detectMimeTypeFromBytes,
        detectImageMime,
        extensionForMime,
        extensionFallbackForMime;

const _uuid = Uuid();

bool hasImageMagicBytes(Uint8List bytes) {
  if (bytes.isEmpty) return false;
  final mime = detectMimeTypeFromBytes(bytes);
  return mime != null && mime.startsWith('image/');
}

bool hasAudioMagicBytes(Uint8List bytes) {
  if (bytes.isEmpty) return false;
  final mime = detectMimeTypeFromBytes(bytes);
  return mime != null && mime.startsWith('audio/');
}

bool hasVideoMagicBytes(Uint8List bytes) {
  if (bytes.isEmpty) return false;
  final mime = detectMimeTypeFromBytes(bytes);
  return mime != null && mime.startsWith('video/');
}

const _renderableImageExtensions = <String>{
  'png',
  'jpg',
  'jpeg',
  'gif',
  'webp',
  'bmp',
  'svg',
};

const _renderableAudioExtensions = <String>{
  'mp3',
  'm4a',
  'aac',
  'wav',
  'ogg',
  'oga',
  'flac',
  'opus',
  'weba',
};

const _renderableVideoExtensions = <String>{
  'mp4',
  'm4v',
  'mov',
  'webm',
  'mkv',
  'avi',
  'flv',
  '3gp',
  'ts',
};

String? _extensionOf(String? name) {
  if (name == null || name.isEmpty) return null;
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
  if (bytes != null && hasVideoMagicBytes(bytes)) return true;
  final ext = _extensionOf(name);
  return _renderableVideoExtensions.contains(ext);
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
  if (bytes != null && hasAudioMagicBytes(bytes)) return true;
  final ext = _extensionOf(name);
  return _renderableAudioExtensions.contains(ext);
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
  if (bytes != null && hasImageMagicBytes(bytes)) return true;
  final ext = _extensionOf(name);
  return _renderableImageExtensions.contains(ext);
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

IconData fileIconForMime(String mimeType, {String? name}) {
  var mime = mimeType.trim().toLowerCase();
  if (mime.isEmpty || mime == unknownMimeType) {
    mime = name == null ? '' : detectMimeType(name: name);
  }
  if (mime.startsWith('video/')) return Icons.video_file_outlined;
  if (mime.startsWith('audio/')) return Icons.audio_file_outlined;
  if (mime.startsWith('image/')) return Icons.image_outlined;
  if (mime == 'application/pdf') return Icons.picture_as_pdf_outlined;
  if (_isArchiveMime(mime)) return Icons.folder_zip_outlined;
  if (mime.contains('excel') ||
      mime.contains('csv') ||
      mime.contains('spreadsheet')) {
    return Icons.table_chart_outlined;
  }
  if (mime.contains('presentation') || mime.contains('powerpoint')) {
    return Icons.slideshow_outlined;
  }
  if (_isCodeMime(mime)) return Icons.code_rounded;
  if (mime.startsWith('text/') ||
      mime.contains('word') ||
      mime.contains('document')) {
    return Icons.description_outlined;
  }
  return Icons.insert_drive_file_outlined;
}

bool _isArchiveMime(String mime) {
  return mime.contains('zip') ||
      mime.contains('tar') ||
      mime.contains('rar') ||
      mime.contains('7z') ||
      mime.contains('compressed') ||
      mime.contains('cd-image');
}

bool _isCodeMime(String mime) {
  const codeMimes = {
    'application/json',
    'application/xml',
    'application/javascript',
    'application/x-sh',
    'application/sql',
    'application/xhtml+xml',
  };
  if (codeMimes.contains(mime)) return true;
  return RegExp(
    r'javascript|xml|yaml|python|ruby|rust|java|c\+\+|csrc|shell|sql|html|css',
  ).hasMatch(mime);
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
