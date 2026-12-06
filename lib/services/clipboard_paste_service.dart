import 'dart:convert';

import 'package:flutter/services.dart';

import '../platform/clipboard/clipboard_paste_contract.dart';
import '../platform/clipboard/clipboard_paste_platform.dart';
import '../utils/file_name_sanitizer.dart';
import '../utils/image_utils.dart';
import '../utils/media_utils.dart';

const _supportedKeyboardMimeTypes = <String>[
  'image/png',
  'image/bmp',
  'image/jpg',
  'image/tiff',
  'image/gif',
  'image/jpeg',
  'image/webp',
];

final _urlPattern = RegExp(r'^(https?://\S+|www\.\S+)$', caseSensitive: false);

class PastedAttachment {
  final String name;
  final String mimeType;
  final Uint8List bytes;

  const PastedAttachment({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  bool get isImage => mimeType.startsWith('image/');

  String get dataUri => 'data:$mimeType;base64,${base64Encode(bytes)}';

  Future<PastedAttachment> preparedForStorage() async {
    if (!isImage) return this;
    final prepared = await prepareImageBytes(bytes);
    if (identical(prepared, bytes)) return this;
    final detectedMime = detectImageMime(prepared) ?? mimeType;
    final ext = extensionForMime(detectedMime);
    if (ext.isEmpty) return this;
    return PastedAttachment(
      name: sanitizeFileNameWithExtension(name, ext),
      mimeType: detectedMime,
      bytes: prepared,
    );
  }

  factory PastedAttachment.fromKeyboardContent(
    KeyboardInsertedContent content,
  ) {
    final bytes = content.data!;
    final mimeType = _supportedKeyboardMimeTypes.contains(content.mimeType)
        ? content.mimeType
        : (detectImageMime(bytes) ?? content.mimeType);
    return PastedAttachment(
      name: _nameFromUri(content.uri, mimeType),
      mimeType: mimeType,
      bytes: bytes,
    );
  }
}

sealed class ClipboardPasteResult {
  const ClipboardPasteResult();

  bool get isEmpty;

  factory ClipboardPasteResult.empty() = ClipboardPasteEmpty;

  factory ClipboardPasteResult.fromText(String text) =>
      ClipboardPasteText(normalizeUrl(text));

  factory ClipboardPasteResult.fromAttachments(
    List<PastedAttachment> attachments,
  ) => ClipboardPasteAttachments(attachments);
}

class ClipboardPasteEmpty extends ClipboardPasteResult {
  const ClipboardPasteEmpty();

  @override
  bool get isEmpty => true;
}

class ClipboardPasteText extends ClipboardPasteResult {
  final String text;

  const ClipboardPasteText(this.text);

  @override
  bool get isEmpty => text.isEmpty;
}

class ClipboardPasteAttachments extends ClipboardPasteResult {
  final List<PastedAttachment> attachments;

  const ClipboardPasteAttachments(this.attachments);

  @override
  bool get isEmpty => attachments.isEmpty;
}

class ClipboardPasteService {
  final Future<ClipboardPastePayload?> Function() _readPayload;

  const ClipboardPasteService({
    Future<ClipboardPastePayload?> Function()? readPayload,
  }) : _readPayload = readPayload ?? _defaultReadPayload;

  Future<ClipboardPasteResult> read() async {
    final payload = await _readPayload();
    if (payload == null) return const ClipboardPasteEmpty();

    final attachments = await _readAttachments(payload);
    if (attachments.isNotEmpty) {
      return ClipboardPasteAttachments(attachments);
    }

    if (prefersLinkPreservation(payload.text)) {
      return ClipboardPasteText(normalizeUrl(payload.text!));
    }

    final text = payload.text;
    if (text == null || text.isEmpty) return const ClipboardPasteEmpty();
    return ClipboardPasteText(normalizeUrl(text));
  }

  Future<List<PastedAttachment>> _readAttachments(
    ClipboardPastePayload payload,
  ) async {
    if (!payload.hasFiles) return const [];
    final result = <PastedAttachment>[];
    for (final file in await payload.files) {
      final mimeType = _resolveMimeType(file);
      final attachment = PastedAttachment(
        name: _resolveName(file, mimeType, result.length),
        mimeType: mimeType,
        bytes: file.bytes,
      );
      result.add(await attachment.preparedForStorage());
    }
    return result;
  }

  static String _resolveMimeType(ClipboardPastedFile file) {
    final detected = detectImageMime(file.bytes);
    if (detected != null) return detected;
    final declared = file.mimeType;
    if (declared != null && declared.isNotEmpty) return declared;
    return unknownMimeType;
  }

  static String _resolveName(
    ClipboardPastedFile file,
    String mimeType,
    int index,
  ) {
    final name = file.name;
    if (name == null || name.isEmpty) {
      return mimeType.startsWith('image/')
          ? 'Pasted image ${index + 1}.${_extensionForMime(mimeType)}'
          : 'Pasted file ${index + 1}';
    }
    if (extensionOf(name) != null) return name;
    return mimeType.startsWith('image/')
        ? '$name.${_extensionForMime(mimeType)}'
        : name;
  }
}

bool prefersLinkPreservation(String? text) {
  if (text == null) return false;
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  if (trimmed.contains('\n')) return false;
  return _urlPattern.hasMatch(trimmed);
}

String normalizeUrl(String text) {
  final trimmed = text.trim();
  if (trimmed.toLowerCase().startsWith('www.')) {
    return 'https://$trimmed';
  }
  return trimmed;
}

String _extensionForMime(String mimeType) {
  final ext = extensionForMime(mimeType);
  return ext.isEmpty ? 'png' : ext;
}

String _nameFromUri(String uri, String mimeType) {
  final segments = Uri.tryParse(uri)?.pathSegments ?? const <String>[];
  final raw = segments.isEmpty ? '' : Uri.decodeComponent(segments.last);
  if (extensionOf(raw) != null) return raw;
  final ext = _extensionForMime(mimeType);
  return 'Pasted image.$ext';
}

Future<ClipboardPastePayload?> _defaultReadPayload() => readClipboardPayload();
