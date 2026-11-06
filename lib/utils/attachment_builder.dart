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
        fileIconForMime;

const _uuid = Uuid();

NoteBlock buildAttachmentBlock({
  required AttachmentType type,
  required String name,
  required String blobId,
  required String mimeType,
  int? sizeBytes,
  int? durationMs,
}) {
  return NoteBlock(
    id: _uuid.v4(),
    type: NoteBlockType.attachment,
    attachment: NoteAttachment(
      id: _uuid.v4(),
      type: type,
      name: name,
      blobId: blobId,
      mimeType: mimeType,
      sizeBytes: sizeBytes,
      durationMs: durationMs,
    ),
  );
}

NoteBlock buildImageBlock({
  required String name,
  required String blobId,
  required String mimeType,
  int? sizeBytes,
}) {
  return buildAttachmentBlock(
    type: AttachmentType.media,
    name: name,
    blobId: blobId,
    mimeType: mimeType,
    sizeBytes: sizeBytes,
  );
}

NoteBlock buildVideoBlock({
  required String name,
  required String blobId,
  String mimeType = 'video/mp4',
  int? sizeBytes,
  int? durationMs,
}) {
  return buildAttachmentBlock(
    type: AttachmentType.video,
    name: name,
    blobId: blobId,
    mimeType: mimeType,
    sizeBytes: sizeBytes,
    durationMs: durationMs,
  );
}

NoteBlock buildFileBlock({
  required String name,
  required String blobId,
  String mimeType = 'application/octet-stream',
  int? sizeBytes,
}) {
  return buildAttachmentBlock(
    type: AttachmentType.file,
    name: name,
    blobId: blobId,
    mimeType: mimeType,
    sizeBytes: sizeBytes,
  );
}
