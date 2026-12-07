import 'dart:async';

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
import '../services/sync_record_codec.dart';
import '../services/sync_service.dart';
import '../services/vault_identity_service.dart';
import 'notes_repository.dart';

class _NoteMetaSnapshot {
  final String title;
  final bool isPinned;
  final List<String> labels;
  final int? colorValue;
  final String? imageBlobId;
  final NoteFolder folder;
  final DateTime? trashedAt;

  const _NoteMetaSnapshot({
    required this.title,
    required this.isPinned,
    required this.labels,
    required this.colorValue,
    required this.imageBlobId,
    required this.folder,
    required this.trashedAt,
  });

  factory _NoteMetaSnapshot.fromNote(Note note) => _NoteMetaSnapshot(
    title: note.title,
    isPinned: note.isPinned,
    labels: List<String>.from(note.labels),
    colorValue: note.colorValue,
    imageBlobId: note.imageBlobId,
    folder: note.folder,
    trashedAt: note.trashedAt?.toUtc(),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _NoteMetaSnapshot &&
          title == other.title &&
          isPinned == other.isPinned &&
          listEquals(labels, other.labels) &&
          colorValue == other.colorValue &&
          imageBlobId == other.imageBlobId &&
          folder == other.folder &&
          trashedAt == other.trashedAt;

  @override
  int get hashCode => Object.hash(
    title,
    isPinned,
    Object.hashAll(labels),
    colorValue,
    imageBlobId,
    folder,
    trashedAt,
  );
}

class EncryptedNotesRepository extends ChangeNotifier
    implements NotesRepository {
  final AppDatabase database;
  final EncryptionService encryptionService;
  final SecretKey secretKey;
  final VaultKeyBundle keyBundle;
  final BlobStorageService blobStorage;
  late final SyncRecordCodec _codec;
  late final MediaCacheService mediaCache;
  final List<Note> _notes = [];
  final Map<String, NoteBlock> _savedBlockSnapshots = {};
  final Map<String, _NoteMetaSnapshot> _savedNoteSnapshots = {};
  final Map<String, List<String>> _savedOrderSnapshots = {};
  SyncService? syncService;

  EncryptedNotesRepository({
    required this.database,
    required this.encryptionService,
    required this.secretKey,
    required this.keyBundle,
    required this.blobStorage,
    List<Note>? initialNotes,
  }) {
    _codec = SyncRecordCodec(
      encryptionService: encryptionService,
      keyBundle: keyBundle,
    );
    mediaCache = MediaCacheService(
      database: database,
      blobStorage: blobStorage,
      encryptionService: encryptionService,
      keyBundle: keyBundle,
    );
    if (initialNotes != null) {
      _notes.addAll(initialNotes);
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      _cacheLoadedSnapshots(initialNotes);
    }
  }

  void _cacheLoadedSnapshots(List<Note> notes) {
    for (final note in notes) {
      _savedNoteSnapshots[note.id] = _NoteMetaSnapshot.fromNote(note);
      _savedOrderSnapshots[note.id] = note.blocks.map((b) => b.id).toList();
      for (final block in note.blocks) {
        _savedBlockSnapshots[block.id] = block;
      }
    }
  }

  static Future<EncryptedNotesRepository> load({
    required AppDatabase database,
    required EncryptionService encryptionService,
    required SecretKey secretKey,
    required BlobStorageService blobStorage,
    VaultKeyBundle? keyBundle,
  }) async {
    final resolvedKeys = keyBundle ?? await VaultKeyBundle.derive(secretKey);
    final codec = SyncRecordCodec(
      encryptionService: encryptionService,
      keyBundle: resolvedKeys,
    );
    final notes = await _loadDecryptedNotes(database, codec);
    return EncryptedNotesRepository(
      database: database,
      encryptionService: encryptionService,
      secretKey: secretKey,
      keyBundle: resolvedKeys,
      blobStorage: blobStorage,
      initialNotes: notes,
    );
  }

  static Future<List<Note>> _loadDecryptedNotes(
    AppDatabase database,
    SyncRecordCodec codec,
  ) async {
    final results = await Future.wait([
      database.getAllNoteEntries(),
      database.getAllBlockEntries(),
    ]);
    final noteRows = results[0] as List<EncryptedNote>;
    final blockRows = results[1] as List<EncryptedBlock>;

    final openedBlocks = await Future.wait(
      blockRows.map((row) async {
        try {
          return await codec.openBlockRecord(
            recordId: row.id,
            payload: row.payload,
          );
        } catch (error) {
          debugPrint('Skipping unreadable block ${row.id}: $error');
          return null;
        }
      }),
    );

    final blocksByNoteId = <String, Map<String, NoteBlock>>{};
    for (final blk in openedBlocks) {
      if (blk == null || blk.deleted || blk.blockJson == null) continue;
      final noteBlock = NoteBlock.fromJson(blk.blockJson!);
      blocksByNoteId.putIfAbsent(blk.noteId, () => {})[blk.id] = noteBlock;
    }

    final decryptedNotes = await Future.wait(
      noteRows.map((entry) async {
        if (entry.payload.isEmpty) return null;
        try {
          final meta = await codec.openNoteRecord(
            recordId: entry.id,
            payload: entry.payload,
          );
          if (meta.deleted) return null;

          List<String> order = const [];
          if (entry.orderPayload.isNotEmpty) {
            try {
              final ord = await codec.openOrderRecord(
                orderRecordId: entry.orderId,
                payload: entry.orderPayload,
              );
              if (!ord.deleted) {
                order = ord.blockOrder;
              }
            } catch (_) {}
          }

          final folder = NoteFolder.values.firstWhere(
            (f) => f.name == meta.folder,
            orElse: () => NoteFolder.notes,
          );

          final noteBlockMap = Map<String, NoteBlock>.from(
            blocksByNoteId[meta.id] ?? const {},
          );
          final blocks = <NoteBlock>[];
          for (final bId in order) {
            final blk = noteBlockMap.remove(bId);
            if (blk != null) {
              blocks.add(blk);
            }
          }
          blocks.addAll(noteBlockMap.values);

          return Note(
            id: meta.id,
            title: meta.title,
            blocks: blocks,
            createdAt: meta.createdAt.toUtc(),
            updatedAt: meta.updatedAt.toUtc(),
            folder: folder,
            isPinned: meta.isPinned,
            labels: meta.labels,
            colorValue: meta.colorValue,
            imageBlobId: meta.imageBlobId,
            trashedAt: meta.trashedAt?.toUtc(),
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
    final updated = await _loadDecryptedNotes(database, _codec);
    _notes.clear();
    _notes.addAll(updated);
    _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _savedBlockSnapshots.clear();
    _savedNoteSnapshots.clear();
    _savedOrderSnapshots.clear();
    _cacheLoadedSnapshots(updated);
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

  static DateTime _monotonicAfter(DateTime? existing, DateTime candidate) {
    final utcCandidate = candidate.toUtc();
    if (existing == null) return utcCandidate;
    final utcExisting = existing.toUtc();
    if (utcExisting.isAfter(utcCandidate) ||
        utcExisting.isAtSameMomentAs(utcCandidate)) {
      return utcExisting.add(const Duration(milliseconds: 1)).toUtc();
    }
    return utcCandidate;
  }

  Future<void> _persistNote(Note note) async {
    final noteRecordId = await keyBundle.noteRecordId(note.id);
    final orderRecordId = await keyBundle.orderRecordId(note.id);
    final noteRefHash = await keyBundle.noteRefHash(note.id);

    final existingBlockRows = await database.getBlocksForNoteHash(noteRefHash);
    final existingBlocksById =
        <String, ({EncryptedBlock row, BlockRecordPayload opened})>{};
    for (final row in existingBlockRows) {
      try {
        final opened = await _codec.openBlockRecord(
          recordId: row.id,
          payload: row.payload,
        );
        existingBlocksById[opened.id] = (row: row, opened: opened);
      } catch (_) {}
    }

    final blockCompanions = <EncryptedBlocksCompanion>[];
    final blockIds = <String>[];

    for (final block in note.blocks) {
      blockIds.add(block.id);
      final prevSnapshot = _savedBlockSnapshots[block.id];
      final existingEntry = existingBlocksById[block.id];
      if (prevSnapshot != null &&
          prevSnapshot == block &&
          existingEntry != null &&
          !existingEntry.opened.deleted) {
        continue;
      }

      final blockRecordId = await keyBundle.blockRecordId(block.id);
      final blockUpdatedAt = _monotonicAfter(
        existingEntry?.opened.updatedAt,
        note.updatedAt,
      );
      final blockPayload = await _codec.sealBlockRecord(
        recordId: blockRecordId,
        block: BlockRecordPayload(
          id: block.id,
          noteId: note.id,
          updatedAt: blockUpdatedAt,
          deleted: false,
          blockJson: block.toJson(),
        ),
      );

      blockCompanions.add(
        EncryptedBlocksCompanion(
          id: Value(blockRecordId),
          noteIdHash: Value(noteRefHash),
          payload: Value(blockPayload),
          isDirty: const Value(true),
          remoteEtag: existingEntry != null
              ? Value(existingEntry.row.remoteEtag)
              : const Value(''),
        ),
      );
      _savedBlockSnapshots[block.id] = block;
    }

    final activeBlockIdSet = blockIds.toSet();
    final nowUtc = DateTime.now().toUtc();
    for (final entry in existingBlocksById.entries) {
      if (!activeBlockIdSet.contains(entry.key) &&
          !entry.value.opened.deleted) {
        final tombstoneAt = _monotonicAfter(
          entry.value.opened.updatedAt,
          nowUtc,
        );
        final tombstonePayload = await _codec.sealBlockRecord(
          recordId: entry.value.row.id,
          block: BlockRecordPayload(
            id: entry.key,
            noteId: note.id,
            updatedAt: tombstoneAt,
            deleted: true,
            blockJson: null,
          ),
        );
        blockCompanions.add(
          EncryptedBlocksCompanion(
            id: Value(entry.value.row.id),
            noteIdHash: Value(noteRefHash),
            payload: Value(tombstonePayload),
            isDirty: const Value(true),
            remoteEtag: Value(entry.value.row.remoteEtag),
          ),
        );
        _savedBlockSnapshots.remove(entry.key);
      }
    }

    if (blockCompanions.isNotEmpty) {
      await database.saveBlockEntries(blockCompanions);
    }

    final existingNoteRow = await database.getNoteByRecordId(noteRecordId);
    NoteRecordPayload? existingMeta;
    OrderRecordPayload? existingOrder;
    if (existingNoteRow != null) {
      if (existingNoteRow.payload.isNotEmpty) {
        try {
          existingMeta = await _codec.openNoteRecord(
            recordId: existingNoteRow.id,
            payload: existingNoteRow.payload,
          );
        } catch (_) {}
      }
      if (existingNoteRow.orderPayload.isNotEmpty) {
        try {
          existingOrder = await _codec.openOrderRecord(
            orderRecordId: existingNoteRow.orderId,
            payload: existingNoteRow.orderPayload,
          );
        } catch (_) {}
      }
    }

    final currentMetaSnapshot = _NoteMetaSnapshot.fromNote(note);
    final metaUnchanged =
        existingMeta != null &&
        !existingMeta.deleted &&
        _savedNoteSnapshots[note.id] == currentMetaSnapshot &&
        existingMeta.folder == note.folder.name &&
        existingMeta.trashedAt?.toUtc() == note.trashedAt?.toUtc();

    final orderUnchanged =
        existingOrder != null &&
        !existingOrder.deleted &&
        listEquals(existingOrder.blockOrder, blockIds);

    if (metaUnchanged && orderUnchanged) {
      return;
    }

    final Uint8List nextPayload;
    final bool nextIsDirty;
    if (existingNoteRow == null || !metaUnchanged) {
      final metaUpdatedAt = _monotonicAfter(
        existingMeta?.updatedAt,
        note.updatedAt,
      );
      nextPayload = await _codec.sealNoteRecord(
        recordId: noteRecordId,
        note: NoteRecordPayload(
          id: note.id,
          folder: note.folder.name,
          createdAt: (existingMeta?.createdAt ?? note.createdAt).toUtc(),
          updatedAt: metaUpdatedAt,
          deleted: false,
          trashedAt: note.trashedAt?.toUtc(),
          version: 1,
          title: note.title,
          isPinned: note.isPinned,
          labels: note.labels,
          colorValue: note.colorValue,
          imageBlobId: note.imageBlobId,
        ),
      );
      nextIsDirty = true;
      _savedNoteSnapshots[note.id] = currentMetaSnapshot;
    } else {
      nextPayload = existingNoteRow.payload;
      nextIsDirty = existingNoteRow.isDirty;
    }

    final Uint8List nextOrderPayload;
    final bool nextOrderIsDirty;
    if (existingNoteRow == null || !orderUnchanged) {
      final orderUpdatedAt = _monotonicAfter(
        existingOrder?.updatedAt,
        note.updatedAt,
      );
      nextOrderPayload = await _codec.sealOrderRecord(
        orderRecordId: orderRecordId,
        order: OrderRecordPayload(
          noteId: note.id,
          blockOrder: blockIds,
          updatedAt: orderUpdatedAt,
          deleted: false,
        ),
      );
      nextOrderIsDirty = true;
      _savedOrderSnapshots[note.id] = List<String>.from(blockIds);
    } else {
      nextOrderPayload = existingNoteRow.orderPayload;
      nextOrderIsDirty = existingNoteRow.orderIsDirty;
    }

    await database.saveNoteEntry(
      EncryptedNotesCompanion(
        id: Value(noteRecordId),
        payload: Value(nextPayload),
        isDirty: Value(nextIsDirty),
        remoteEtag: existingNoteRow != null
            ? Value(existingNoteRow.remoteEtag)
            : const Value(''),
        orderId: Value(orderRecordId),
        orderPayload: Value(nextOrderPayload),
        orderIsDirty: Value(nextOrderIsDirty),
        orderRemoteEtag: existingNoteRow != null
            ? Value(existingNoteRow.orderRemoteEtag)
            : const Value(''),
      ),
    );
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
        final nextUpdatedAt = _monotonicAfter(current.updatedAt, now);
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
        final nextUpdatedAt = _monotonicAfter(current.updatedAt, now);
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

  Future<void> _writeNoteTombstone(String noteId, DateTime now) async {
    final noteRecordId = await keyBundle.noteRecordId(noteId);
    final orderRecordId = await keyBundle.orderRecordId(noteId);
    final noteRefHash = await keyBundle.noteRefHash(noteId);

    final existingNoteRow = await database.getNoteByRecordId(noteRecordId);
    NoteRecordPayload? existingMeta;
    OrderRecordPayload? existingOrder;
    if (existingNoteRow != null) {
      if (existingNoteRow.payload.isNotEmpty) {
        try {
          existingMeta = await _codec.openNoteRecord(
            recordId: existingNoteRow.id,
            payload: existingNoteRow.payload,
          );
        } catch (_) {}
      }
      if (existingNoteRow.orderPayload.isNotEmpty) {
        try {
          existingOrder = await _codec.openOrderRecord(
            orderRecordId: existingNoteRow.orderId,
            payload: existingNoteRow.orderPayload,
          );
        } catch (_) {}
      }
    }

    final metaDeletedAt = _monotonicAfter(existingMeta?.updatedAt, now);
    final orderDeletedAt = _monotonicAfter(existingOrder?.updatedAt, now);

    final noteTombstone = await _codec.sealNoteRecord(
      recordId: noteRecordId,
      note: NoteRecordPayload(
        id: noteId,
        folder: 'trash',
        createdAt: (existingMeta?.createdAt ?? metaDeletedAt).toUtc(),
        updatedAt: metaDeletedAt,
        deleted: true,
        trashedAt: null,
        version: 1,
        title: '',
        isPinned: false,
        labels: const [],
        colorValue: null,
        imageBlobId: null,
      ),
    );
    final orderTombstone = await _codec.sealOrderRecord(
      orderRecordId: orderRecordId,
      order: OrderRecordPayload(
        noteId: noteId,
        blockOrder: const [],
        updatedAt: orderDeletedAt,
        deleted: true,
      ),
    );

    await database.saveNoteEntry(
      EncryptedNotesCompanion(
        id: Value(noteRecordId),
        payload: Value(noteTombstone),
        isDirty: const Value(true),
        remoteEtag: existingNoteRow != null
            ? Value(existingNoteRow.remoteEtag)
            : const Value(''),
        orderId: Value(orderRecordId),
        orderPayload: Value(orderTombstone),
        orderIsDirty: const Value(true),
        orderRemoteEtag: existingNoteRow != null
            ? Value(existingNoteRow.orderRemoteEtag)
            : const Value(''),
      ),
    );

    final blockRows = await database.getBlocksForNoteHash(noteRefHash);
    final blockCompanions = <EncryptedBlocksCompanion>[];
    for (final row in blockRows) {
      try {
        final opened = await _codec.openBlockRecord(
          recordId: row.id,
          payload: row.payload,
        );
        _savedBlockSnapshots.remove(opened.id);
        final blockDeletedAt = _monotonicAfter(opened.updatedAt, now);
        final payload = await _codec.sealBlockRecord(
          recordId: row.id,
          block: BlockRecordPayload(
            id: opened.id,
            noteId: noteId,
            updatedAt: blockDeletedAt,
            deleted: true,
            blockJson: null,
          ),
        );
        blockCompanions.add(
          EncryptedBlocksCompanion(
            id: Value(row.id),
            noteIdHash: Value(noteRefHash),
            payload: Value(payload),
            isDirty: const Value(true),
            remoteEtag: Value(row.remoteEtag),
          ),
        );
      } catch (_) {}
    }
    if (blockCompanions.isNotEmpty) {
      await database.saveBlockEntries(blockCompanions);
    }
  }

  @override
  Future<void> deleteNote(String id) async {
    _notes.removeWhere((element) => element.id == id);
    _savedNoteSnapshots.remove(id);
    _savedOrderSnapshots.remove(id);
    notifyListeners();
    await _writeNoteTombstone(id, DateTime.now().toUtc());
    syncService?.scheduleSync();
  }

  @override
  Future<void> deleteNotes(Iterable<String> ids) async {
    final idSet = ids.toSet();
    if (idSet.isEmpty) return;
    _notes.removeWhere((element) => idSet.contains(element.id));
    for (final id in idSet) {
      _savedNoteSnapshots.remove(id);
      _savedOrderSnapshots.remove(id);
    }
    notifyListeners();
    final now = DateTime.now().toUtc();
    for (final id in idSet) {
      await _writeNoteTombstone(id, now);
    }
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
      key: keyBundle.blobKey,
      mimeType: mimeType,
      customBlobId: customBlobId,
    );
    BlobCacheService().put(blobId, bytes);
    final now = DateTime.now().toUtc();
    await mediaCache.saveBlobMetadata(
      blobId: blobId,
      sizeBytes: bytes.length,
      mimeType: mimeType,
      createdAt: now,
      lastAccessedAt: now,
      isUploaded: false,
      isDownloaded: true,
      isPinned: false,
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
    final bytes = await blobStorage.readBlobBytes(
      blobId,
      key: keyBundle.blobKey,
    );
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
    _savedNoteSnapshots.clear();
    _savedOrderSnapshots.clear();
    notifyListeners();
    await database.clearAllData();
    await blobStorage.clearAllBlobs();
  }
}
