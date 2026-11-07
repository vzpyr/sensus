import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/note.dart';

abstract class NotesRepository implements Listenable {
  List<Note> getAllNotes();
  List<Note> getNotesByFolder(NoteFolder folder);
  Future<void> saveNote(Note note);
  Future<void> updateNotesFolder(Iterable<String> ids, NoteFolder folder);
  Future<void> updateNotesPinned(Iterable<String> ids, bool isPinned);
  Future<void> deleteNote(String id);
  Future<void> deleteNotes(Iterable<String> ids);
  Future<String> storeBlob(
    Uint8List bytes, {
    String? mimeType,
    String? customBlobId,
  });
  Future<Uint8List> readBlobBytes(String blobId);
  Future<void> deleteBlob(String blobId);
  Future<List<String>> listAllBlobIds();
  Future<void> cleanupOrphanBlobs();
  Future<bool> isBlobDownloaded(String blobId);
  Future<bool> isBlobPinned(String blobId);
  Future<void> setBlobPinned(String blobId, bool isPinned);
  Future<void> evictBlob(String blobId);
  Future<int> getMediaCacheUsage();
  Future<void> clearMediaCache();
}
