import 'dart:async';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../models/note.dart';
import '../models/note_block.dart';
import '../services/blob_cache_service.dart';
import '../services/blob_storage_service.dart';
import '../services/encryption_service.dart';
import '../services/media_cache_service.dart';
import '../services/sync_service.dart';
import 'notes_repository.dart';

class EncryptedNotesRepository extends ChangeNotifier
    implements NotesRepository {
  final AppDatabase database;
  final EncryptionService encryptionService;
  final SecretKey secretKey;
  final BlobStorageService blobStorage;
  late final MediaCacheService mediaCache;
  final List<Note> _notes = [];
  final Map<String, NoteBlock> _savedBlockSnapshots = {};
  final Map<String, String> _savedNoteMetadata = {};
  SyncService? syncService;

  EncryptedNotesRepository({
    required this.database,
    required this.encryptionService,
    required this.secretKey,
    required this.blobStorage,
    List<Note>? initialNotes,
  }) {
    mediaCache = MediaCacheService(
      database: database,
      blobStorage: blobStorage,
    );
    if (initialNotes != null) {
      _notes.addAll(initialNotes);
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      for (final note in initialNotes) {
        for (final block in note.blocks) {
          _savedBlockSnapshots[block.id] = block;
        }
      }
    }
  }

  static Future<EncryptedNotesRepository> load({
    required AppDatabase database,
    required EncryptionService encryptionService,
    required SecretKey secretKey,
    required BlobStorageService blobStorage,
  }) async {
    final notes = await _loadDecryptedNotes(
      database,
      encryptionService,
      secretKey,
    );
    return EncryptedNotesRepository(
      database: database,
      encryptionService: encryptionService,
      secretKey: secretKey,
      blobStorage: blobStorage,
      initialNotes: notes,
    );
  }

  static Future<List<Note>> _loadDecryptedNotes(
    AppDatabase database,
    EncryptionService encryptionService,
    SecretKey secretKey,
  ) async {
    final results = await Future.wait([
      database.getAllNotes(),
      database.getActiveBlocks(),
    ]);
    final encryptedEntries = results[0] as List<EncryptedNote>;
    final allBlocks = results[1] as List<EncryptedBlock>;

    final blocksByNoteId = <String, List<EncryptedBlock>>{};
    for (final block in allBlocks) {
      blocksByNoteId.putIfAbsent(block.noteId, () => []).add(block);
    }

    final decryptedNotes = await Future.wait(
      encryptedEntries.map((entry) async {
        try {
          final box = SecretBox(
            entry.ciphertext,
            nonce: entry.nonce,
            mac: Mac(entry.mac),
          );
          final jsonStr = await encryptionService.decrypt(
            secretBox: box,
            key: secretKey,
          );
          final map = jsonDecode(jsonStr) as Map<String, dynamic>;
          final folder = NoteFolder.values.firstWhere(
            (f) => f.name == entry.folder,
            orElse: () => NoteFolder.notes,
          );
          final labelsRaw = map['labels'] as List<dynamic>?;
          final labels = labelsRaw != null
              ? labelsRaw.map((e) => e.toString()).toList()
              : const <String>[];

          final localBlocks = blocksByNoteId[entry.id] ?? const [];
          List<NoteBlock> blocks = [];

          List<String> order = [];
          try {
            final decoded = jsonDecode(entry.blockOrder) as List<dynamic>;
            order = decoded.map((e) => e.toString()).toList();
          } catch (_) {}

          if (localBlocks.isNotEmpty) {
            final decryptedBlockEntries = await Future.wait(
              localBlocks.map((b) async {
                try {
                  final bBox = SecretBox(
                    b.ciphertext,
                    nonce: b.nonce,
                    mac: Mac(b.mac),
                  );
                  final bJson = await encryptionService.decrypt(
                    secretBox: bBox,
                    key: secretKey,
                  );
                  final bData = jsonDecode(bJson) as Map<String, dynamic>;
                  return MapEntry(b.id, NoteBlock.fromJson(bData));
                } catch (_) {
                  return null;
                }
              }),
            );

            final blockMap = <String, NoteBlock>{};
            for (final bEntry in decryptedBlockEntries) {
              if (bEntry != null) {
                blockMap[bEntry.key] = bEntry.value;
              }
            }

            for (final bId in order) {
              final blk = blockMap.remove(bId);
              if (blk != null) {
                blocks.add(blk);
              }
            }
            blocks.addAll(blockMap.values);
          } else {
            final blocksRaw = map['blocks'] as List<dynamic>? ?? [];
            blocks = blocksRaw
                .map((b) => NoteBlock.fromJson(b as Map<String, dynamic>))
                .toList();
          }

          return Note(
            id: entry.id,
            title: map['title'] as String? ?? '',
            blocks: blocks,
            createdAt: entry.createdAt.toUtc(),
            updatedAt: entry.updatedAt.toUtc(),
            folder: folder,
            isPinned: map['isPinned'] as bool? ?? false,
            labels: labels,
            colorValue: map['colorValue'] as int?,
            imageBlobId: map['imageBlobId'] as String?,
            trashedAt: entry.trashedAt?.toUtc(),
          );
        } catch (error) {
          debugPrint('Skipping unreadable note ${entry.id}: $error');
          return null;
        }
      }),
    );

    return decryptedNotes.whereType<Note>().toList();
  }

  Future<void> reloadFromDatabase() async {
    final updated = await _loadDecryptedNotes(
      database,
      encryptionService,
      secretKey,
    );
    _notes.clear();
    _notes.addAll(updated);
    _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _savedBlockSnapshots.clear();
    _savedNoteMetadata.clear();
    for (final note in updated) {
      for (final block in note.blocks) {
        _savedBlockSnapshots[block.id] = block;
      }
      _savedNoteMetadata[note.id] = jsonEncode({
        'title': note.title,
        'isPinned': note.isPinned,
        'labels': note.labels,
        'colorValue': note.colorValue,
        'imageBlobId': note.imageBlobId,
      });
    }
    notifyListeners();
  }

  @override
  List<Note> getAllNotes() {
    return List.unmodifiable(_notes);
  }

  @override
  List<Note> getNotesByFolder(NoteFolder folder) {
    return _notes.where((note) => note.folder == folder).toList();
  }

  @override
  Future<void> saveNote(Note note) async {
    final index = _notes.indexWhere((element) => element.id == note.id);
    if (index >= 0) {
      _notes[index] = note;
    } else {
      _notes.insert(0, note);
    }
    _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();

    await _persistNote(note);
    syncService?.scheduleSync();
  }

  Future<void> _persistNote(Note note) async {
    final metadataPayload = jsonEncode({
      'title': note.title,
      'isPinned': note.isPinned,
      'labels': note.labels,
      'colorValue': note.colorValue,
      'imageBlobId': note.imageBlobId,
    });

    final existingBlocks = await database.getBlocksForNote(note.id);
    final existingBlockMap = {for (final b in existingBlocks) b.id: b};

    final blockCompanions = <EncryptedBlocksCompanion>[];
    final blockIds = <String>[];

    for (final block in note.blocks) {
      blockIds.add(block.id);
      final prevSnapshot = _savedBlockSnapshots[block.id];
      if (prevSnapshot != null &&
          prevSnapshot == block &&
          existingBlockMap.containsKey(block.id)) {
        continue;
      }

      final blockJson = jsonEncode(block.toJson());
      final bBox = await encryptionService.encrypt(
        plaintext: blockJson,
        key: secretKey,
      );

      DateTime blockUpdatedAt = note.updatedAt.toUtc();
      final prev = existingBlockMap[block.id];
      if (prev != null &&
          (prev.updatedAt.isAfter(blockUpdatedAt) ||
              prev.updatedAt.isAtSameMomentAs(blockUpdatedAt))) {
        blockUpdatedAt = prev.updatedAt
            .add(const Duration(milliseconds: 1))
            .toUtc();
      }

      blockCompanions.add(
        EncryptedBlocksCompanion(
          id: Value(block.id),
          noteId: Value(note.id),
          updatedAt: Value(blockUpdatedAt),
          deleted: const Value(false),
          nonce: Value(Uint8List.fromList(bBox.nonce)),
          ciphertext: Value(Uint8List.fromList(bBox.cipherText)),
          mac: Value(Uint8List.fromList(bBox.mac.bytes)),
          isDirty: const Value(true),
        ),
      );
      _savedBlockSnapshots[block.id] = block;
    }

    final activeBlockIdSet = blockIds.toSet();
    for (final ex in existingBlocks) {
      if (!activeBlockIdSet.contains(ex.id)) {
        await database.deleteBlockEntry(ex.id, tombstone: true);
        _savedBlockSnapshots.remove(ex.id);
      }
    }

    if (blockCompanions.isNotEmpty) {
      await database.saveBlockEntries(blockCompanions);
    }

    final existingNote = await database.getNoteById(note.id);
    final blockOrderJson = jsonEncode(blockIds);
    final metadataUnchanged =
        existingNote != null &&
        _savedNoteMetadata[note.id] == metadataPayload &&
        existingNote.folder == note.folder.name &&
        existingNote.blockOrder == blockOrderJson &&
        existingNote.trashedAt?.toUtc() == note.trashedAt?.toUtc() &&
        !existingNote.deleted;

    if (!metadataUnchanged) {
      final noteBox = await encryptionService.encrypt(
        plaintext: metadataPayload,
        key: secretKey,
      );

      DateTime blockOrderUpdatedAt = note.updatedAt.toUtc();
      if (existingNote != null) {
        if (existingNote.blockOrder == blockOrderJson) {
          blockOrderUpdatedAt = existingNote.blockOrderUpdatedAt.toUtc();
        } else if (existingNote.blockOrderUpdatedAt.isAfter(
              blockOrderUpdatedAt,
            ) ||
            existingNote.blockOrderUpdatedAt.isAtSameMomentAs(
              blockOrderUpdatedAt,
            )) {
          blockOrderUpdatedAt = existingNote.blockOrderUpdatedAt
              .add(const Duration(milliseconds: 1))
              .toUtc();
        }
      }

      await database.saveNoteEntry(
        EncryptedNotesCompanion(
          id: Value(note.id),
          folder: Value(note.folder.name),
          createdAt: Value(note.createdAt.toUtc()),
          updatedAt: Value(note.updatedAt.toUtc()),
          version: const Value(1),
          deleted: const Value(false),
          nonce: Value(Uint8List.fromList(noteBox.nonce)),
          ciphertext: Value(Uint8List.fromList(noteBox.cipherText)),
          mac: Value(Uint8List.fromList(noteBox.mac.bytes)),
          blockOrder: Value(blockOrderJson),
          blockOrderUpdatedAt: Value(blockOrderUpdatedAt),
          trashedAt: Value(note.trashedAt?.toUtc()),
          isDirty: const Value(true),
        ),
      );
      _savedNoteMetadata[note.id] = metadataPayload;
    }
  }

  @override
  Future<void> updateNotesFolder(
    Iterable<String> ids,
    NoteFolder folder,
  ) async {
    final idSet = ids.toSet();
    final now = DateTime.now().toUtc();
    final updatedNotes = <Note>[];
    for (int i = 0; i < _notes.length; i++) {
      if (idSet.contains(_notes[i].id)) {
        final current = _notes[i];
        final nextUpdatedAt =
            (current.updatedAt.isAfter(now) ||
                current.updatedAt.isAtSameMomentAs(now))
            ? current.updatedAt.add(const Duration(milliseconds: 1)).toUtc()
            : now;
        _notes[i] = current.copyWith(
          folder: folder,
          updatedAt: nextUpdatedAt,
          trashedAt: folder == NoteFolder.trash ? nextUpdatedAt : null,
          clearTrashedAt: folder != NoteFolder.trash,
        );
        updatedNotes.add(_notes[i]);
      }
    }
    if (updatedNotes.isNotEmpty) {
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      notifyListeners();
      await Future.wait(updatedNotes.map(_persistNote));
      syncService?.scheduleSync();
    }
  }

  @override
  Future<void> updateNotesPinned(Iterable<String> ids, bool isPinned) async {
    final idSet = ids.toSet();
    final now = DateTime.now().toUtc();
    final updatedNotes = <Note>[];
    for (int i = 0; i < _notes.length; i++) {
      if (idSet.contains(_notes[i].id) && _notes[i].isPinned != isPinned) {
        final current = _notes[i];
        final nextUpdatedAt =
            (current.updatedAt.isAfter(now) ||
                current.updatedAt.isAtSameMomentAs(now))
            ? current.updatedAt.add(const Duration(milliseconds: 1)).toUtc()
            : now;
        _notes[i] = current.copyWith(
          isPinned: isPinned,
          updatedAt: nextUpdatedAt,
        );
        updatedNotes.add(_notes[i]);
      }
    }
    if (updatedNotes.isNotEmpty) {
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      notifyListeners();
      await Future.wait(updatedNotes.map(_persistNote));
      syncService?.scheduleSync();
    }
  }

  @override
  Future<void> deleteNote(String id) async {
    _notes.removeWhere((element) => element.id == id);
    _savedNoteMetadata.remove(id);
    notifyListeners();
    await database.deleteNoteEntry(id, tombstone: true);
    syncService?.scheduleSync();
  }

  @override
  Future<void> deleteNotes(Iterable<String> ids) async {
    final idSet = ids.toSet();
    _notes.removeWhere((element) => idSet.contains(element.id));
    for (final id in idSet) {
      _savedNoteMetadata.remove(id);
    }
    notifyListeners();
    await database.deleteNotesEntries(idSet.toList(), tombstone: true);
    syncService?.scheduleSync();
  }

  @override
  Future<String> storeBlob(
    Uint8List bytes, {
    String? mimeType,
    String? customBlobId,
  }) async {
    final blobId = await blobStorage.storeBlob(
      bytes: bytes,
      key: secretKey,
      mimeType: mimeType,
      customBlobId: customBlobId,
    );
    BlobCacheService().put(blobId, bytes);
    final now = DateTime.now().toUtc();
    await database.saveLocalBlob(
      LocalBlobsCompanion(
        id: Value(blobId),
        sizeBytes: Value(bytes.length),
        mimeType: Value(mimeType),
        createdAt: Value(now),
        lastAccessedAt: Value(now),
        isUploaded: const Value(false),
        isDownloaded: const Value(true),
        isPinned: const Value(false),
      ),
    );
    return blobId;
  }

  @override
  Future<Uint8List> readBlobBytes(String blobId) async {
    final cached = BlobCacheService().get(blobId);
    if (cached != null) {
      unawaited(mediaCache.recordAccess(blobId));
      return cached;
    }
    final hasBlob = await blobStorage.hasBlob(blobId);
    if (!hasBlob && syncService != null) {
      await syncService!.downloadBlobOnDemand(blobId);
    }
    final bytes = await blobStorage.readBlobBytes(blobId, key: secretKey);
    BlobCacheService().put(blobId, bytes);
    unawaited(mediaCache.recordAccess(blobId));
    return bytes;
  }

  @override
  Future<bool> isBlobDownloaded(String blobId) =>
      mediaCache.isBlobDownloaded(blobId);

  @override
  Future<bool> isBlobPinned(String blobId) => mediaCache.isBlobPinned(blobId);

  @override
  Future<void> setBlobPinned(String blobId, bool isPinned) =>
      mediaCache.setBlobPinned(blobId, isPinned);

  @override
  Future<void> evictBlob(String blobId) => mediaCache.evictBlob(blobId);

  @override
  Future<int> getMediaCacheUsage() => mediaCache.getCacheUsageBytes();

  @override
  Future<void> clearMediaCache() => mediaCache.clearMediaCache();

  @override
  Future<void> deleteBlob(String blobId) async {
    BlobCacheService().remove(blobId);
    await blobStorage.deleteBlob(blobId);
    await database.deleteLocalBlob(blobId);
  }

  @override
  Future<List<String>> listAllBlobIds() async {
    return blobStorage.getAllBlobIds();
  }

  @override
  Future<void> cleanupOrphanBlobs() async {
    final allReferenced = <String>{};
    for (final note in getAllNotes()) {
      if (note.imageBlobId != null && note.imageBlobId!.isNotEmpty) {
        allReferenced.add(note.imageBlobId!);
      }
      for (final block in note.blocks) {
        if (block.type == NoteBlockType.attachment &&
            block.attachment != null) {
          if (block.attachment!.blobId.isNotEmpty) {
            allReferenced.add(block.attachment!.blobId);
          }
        }
      }
    }

    final allBlobs = await listAllBlobIds();
    for (final blobId in allBlobs) {
      if (!allReferenced.contains(blobId)) {
        await deleteBlob(blobId);
      }
    }
  }

  Future<void> clearAll() async {
    _notes.clear();
    _savedBlockSnapshots.clear();
    _savedNoteMetadata.clear();
    notifyListeners();
    await database.clearAllData();
    await blobStorage.clearAllBlobs();
  }
}
