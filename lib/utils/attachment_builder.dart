import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../models/note_attachment.dart';
import '../models/note_block.dart';

export 'media_utils.dart'
    show
        buildMediaBlock,
        buildAudioBlock,
        buildVideoBlock,
        isAudioMedia,
        isImageMedia,
        isVideoMedia,
        isFileMedia,
        detectMimeType,
        formatFileSize,
        formatDuration,
        fileIconForName;

const _uuid = Uuid();

NoteBlock buildAttachmentBlock({
  required AttachmentType type,
  required String name,
  required Uint8List bytes,
  required String mimeType,
}) {
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: type,
      name: name,
      data: 'data:$mimeType;base64,${base64Encode(bytes)}',
      sizeBytes: bytes.length,
    ),
  );
}

NoteBlock buildImageBlock({
  required String name,
  required Uint8List bytes,
  required String mimeType,
}) {
  return buildAttachmentBlock(
    type: AttachmentType.media,
    name: name,
    bytes: bytes,
    mimeType: mimeType,
  );
}

NoteBlock buildVideoBlock({
  required String name,
  required Uint8List bytes,
  String mimeType = 'video/mp4',
}) {
  return buildAttachmentBlock(
    type: AttachmentType.video,
    name: name,
    bytes: bytes,
    mimeType: mimeType,
  );
}

NoteBlock buildFileBlock({
  required String name,
  required Uint8List bytes,
  String mimeType = 'application/octet-stream',
}) {
  return buildAttachmentBlock(
    type: AttachmentType.file,
    name: name,
    bytes: bytes,
    mimeType: mimeType,
  );
}
