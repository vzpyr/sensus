import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class VaultConfigs extends Table {
  TextColumn get id => text()();
  BlobColumn get salt => blob()();
  BlobColumn get canaryNonce => blob()();
  BlobColumn get canaryCiphertext => blob()();
  BlobColumn get canaryMac => blob()();

  @override
  Set<Column> get primaryKey => {id};
}

class EncryptedNotes extends Table {
  TextColumn get id => text()();
  BlobColumn get payload => blob()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();
  TextColumn get remoteEtag => text().withDefault(const Constant(''))();
  TextColumn get orderId => text()();
  BlobColumn get orderPayload => blob()();
  BoolColumn get orderIsDirty => boolean().withDefault(const Constant(true))();
  TextColumn get orderRemoteEtag => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

class EncryptedBlocks extends Table {
  TextColumn get id => text()();
  TextColumn get noteIdHash => text()();
  BlobColumn get payload => blob()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();
  TextColumn get remoteEtag => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncSettings extends Table {
  TextColumn get id => text()();
  BlobColumn get payload => blob()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalBlobs extends Table {
  TextColumn get id => text()();
  BlobColumn get payload => blob()();
  BoolColumn get isUploaded => boolean().withDefault(const Constant(false))();
  BoolColumn get isDownloaded => boolean().withDefault(const Constant(true))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    VaultConfigs,
    EncryptedNotes,
    EncryptedBlocks,
    SyncSettings,
    LocalBlobs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e])
    : super(
        e ??
            driftDatabase(
              name: 'sensus',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_notes_dirty ON encrypted_notes (is_dirty);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_notes_order_dirty ON encrypted_notes (order_is_dirty);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_notes_order_id ON encrypted_notes (order_id);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_blocks_note_hash ON encrypted_blocks (note_id_hash);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_blocks_dirty ON encrypted_blocks (is_dirty);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_blobs_uploaded ON local_blobs (is_uploaded);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_blobs_downloaded ON local_blobs (is_downloaded);',
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );

  Future<VaultConfig?> getVaultConfig() {
    return (select(
      vaultConfigs,
    )..where((t) => t.id.equals('default'))).getSingleOrNull();
  }

  Future<void> saveVaultConfig({
    required Uint8List salt,
    required Uint8List canaryNonce,
    required Uint8List canaryCiphertext,
    required Uint8List canaryMac,
  }) {
    return into(vaultConfigs).insertOnConflictUpdate(
      VaultConfigsCompanion.insert(
        id: 'default',
        salt: salt,
        canaryNonce: canaryNonce,
        canaryCiphertext: canaryCiphertext,
        canaryMac: canaryMac,
      ),
    );
  }

  Future<List<EncryptedNote>> getAllNoteEntries() {
    return select(encryptedNotes).get();
  }

  Future<List<EncryptedNote>> getDirtyNoteEntries() {
    return (select(encryptedNotes)
          ..where((t) => t.isDirty.equals(true) | t.orderIsDirty.equals(true)))
        .get();
  }

  Future<EncryptedNote?> getNoteByRecordId(String recordId) {
    return (select(
      encryptedNotes,
    )..where((t) => t.id.equals(recordId))).getSingleOrNull();
  }

  Future<EncryptedNote?> getNoteByOrderRecordId(String orderRecordId) {
    return (select(
      encryptedNotes,
    )..where((t) => t.orderId.equals(orderRecordId))).getSingleOrNull();
  }

  Future<void> saveNoteEntry(EncryptedNotesCompanion note) {
    return into(encryptedNotes).insertOnConflictUpdate(note);
  }

  Future<List<EncryptedBlock>> getAllBlockEntries() {
    return select(encryptedBlocks).get();
  }

  Future<List<EncryptedBlock>> getBlocksForNoteHash(String noteIdHash) {
    return (select(
      encryptedBlocks,
    )..where((t) => t.noteIdHash.equals(noteIdHash))).get();
  }

  Future<List<EncryptedBlock>> getDirtyBlockEntries() {
    return (select(
      encryptedBlocks,
    )..where((t) => t.isDirty.equals(true))).get();
  }

  Future<EncryptedBlock?> getBlockByRecordId(String recordId) {
    return (select(
      encryptedBlocks,
    )..where((t) => t.id.equals(recordId))).getSingleOrNull();
  }

  Future<void> saveBlockEntry(EncryptedBlocksCompanion block) {
    return into(encryptedBlocks).insertOnConflictUpdate(block);
  }

  Future<void> saveBlockEntries(List<EncryptedBlocksCompanion> blocks) {
    if (blocks.isEmpty) return Future.value();
    return batch((b) {
      b.insertAllOnConflictUpdate(encryptedBlocks, blocks);
    });
  }

  Future<void> applyAckedRecords({
    required Map<String, ({Uint8List pushedNonce, String newEtag})> noteAcks,
    required Map<String, ({Uint8List pushedNonce, String newEtag})> orderAcks,
    required Map<String, ({Uint8List pushedNonce, String newEtag})> blockAcks,
  }) async {
    if (noteAcks.isEmpty && orderAcks.isEmpty && blockAcks.isEmpty) return;
    await transaction(() async {
      for (final entry in noteAcks.entries) {
        final existing = await getNoteByRecordId(entry.key);
        if (existing == null) continue;
        final matches = _startsWithBytes(
          existing.payload,
          entry.value.pushedNonce,
        );
        await (update(
          encryptedNotes,
        )..where((t) => t.id.equals(entry.key))).write(
          EncryptedNotesCompanion(
            remoteEtag: Value(entry.value.newEtag),
            isDirty: matches ? const Value(false) : const Value.absent(),
          ),
        );
      }
      for (final entry in orderAcks.entries) {
        final existing = await getNoteByOrderRecordId(entry.key);
        if (existing == null) continue;
        final matches = _startsWithBytes(
          existing.orderPayload,
          entry.value.pushedNonce,
        );
        await (update(
          encryptedNotes,
        )..where((t) => t.orderId.equals(entry.key))).write(
          EncryptedNotesCompanion(
            orderRemoteEtag: Value(entry.value.newEtag),
            orderIsDirty: matches ? const Value(false) : const Value.absent(),
          ),
        );
      }
      for (final entry in blockAcks.entries) {
        final existing = await getBlockByRecordId(entry.key);
        if (existing == null) continue;
        final matches = _startsWithBytes(
          existing.payload,
          entry.value.pushedNonce,
        );
        await (update(
          encryptedBlocks,
        )..where((t) => t.id.equals(entry.key))).write(
          EncryptedBlocksCompanion(
            remoteEtag: Value(entry.value.newEtag),
            isDirty: matches ? const Value(false) : const Value.absent(),
          ),
        );
      }
    });
  }

  static bool _startsWithBytes(Uint8List data, Uint8List prefix) {
    if (prefix.isEmpty || data.length < prefix.length) return false;
    for (int i = 0; i < prefix.length; i++) {
      if (data[i] != prefix[i]) return false;
    }
    return true;
  }

  Future<void> markAllDirty({bool clearEtags = false}) async {
    await update(encryptedNotes).write(
      EncryptedNotesCompanion(
        isDirty: const Value(true),
        orderIsDirty: const Value(true),
        remoteEtag: clearEtags ? const Value('') : const Value.absent(),
        orderRemoteEtag: clearEtags ? const Value('') : const Value.absent(),
      ),
    );
    await update(encryptedBlocks).write(
      EncryptedBlocksCompanion(
        isDirty: const Value(true),
        remoteEtag: clearEtags ? const Value('') : const Value.absent(),
      ),
    );
    await update(localBlobs)
        .write(const LocalBlobsCompanion(isUploaded: Value(false)));
  }

  Future<void> markUnackedDirtyForReset(Set<String> ackedIds) async {
    await transaction(() async {
      final notes = await getAllNoteEntries();
      for (final n in notes) {
        final noteAcked = ackedIds.contains(n.id);
        final orderAcked = ackedIds.contains(n.orderId);
        if (!noteAcked || !orderAcked) {
          await (update(encryptedNotes)..where((t) => t.id.equals(n.id))).write(
            EncryptedNotesCompanion(
              isDirty: noteAcked ? const Value.absent() : const Value(true),
              remoteEtag: noteAcked ? const Value.absent() : const Value(''),
              orderIsDirty: orderAcked
                  ? const Value.absent()
                  : const Value(true),
              orderRemoteEtag: orderAcked
                  ? const Value.absent()
                  : const Value(''),
            ),
          );
        }
      }
      final blocks = await getAllBlockEntries();
      for (final b in blocks) {
        if (!ackedIds.contains(b.id)) {
          await (update(
            encryptedBlocks,
          )..where((t) => t.id.equals(b.id))).write(
            const EncryptedBlocksCompanion(
              isDirty: Value(true),
              remoteEtag: Value(''),
            ),
          );
        }
      }
      await update(localBlobs)
          .write(const LocalBlobsCompanion(isUploaded: Value(false)));
    });
  }

  Future<Uint8List?> getSyncSettingsPayload() async {
    final row = await (select(
      syncSettings,
    )..where((t) => t.id.equals('default'))).getSingleOrNull();
    return row?.payload;
  }

  Future<void> saveSyncSettingsPayload(Uint8List payload) {
    return into(syncSettings).insertOnConflictUpdate(
      SyncSettingsCompanion.insert(id: 'default', payload: payload),
    );
  }

  Future<LocalBlob?> getLocalBlob(String id) {
    return (select(
      localBlobs,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> saveLocalBlob(LocalBlobsCompanion blob) {
    return into(localBlobs).insertOnConflictUpdate(blob);
  }

  Future<void> updateBlobPayload(String id, Uint8List payload) {
    return (update(localBlobs)..where((t) => t.id.equals(id))).write(
      LocalBlobsCompanion(payload: Value(payload)),
    );
  }

  Future<List<LocalBlob>> getPendingUploadBlobs() {
    return (select(localBlobs)..where((t) => t.isUploaded.equals(false))).get();
  }

  Future<void> markBlobUploaded(String id) {
    return (update(localBlobs)..where((t) => t.id.equals(id))).write(
      const LocalBlobsCompanion(isUploaded: Value(true)),
    );
  }

  Future<List<LocalBlob>> getDownloadedBlobs() {
    return (select(
      localBlobs,
    )..where((t) => t.isDownloaded.equals(true))).get();
  }

  Future<List<LocalBlob>> getUnpinnedDownloadedBlobs() {
    return (select(
          localBlobs,
        )..where((t) => t.isDownloaded.equals(true) & t.isPinned.equals(false)))
        .get();
  }

  Future<void> setBlobPinned(String id, bool pinned) {
    return (update(localBlobs)..where((t) => t.id.equals(id))).write(
      LocalBlobsCompanion(isPinned: Value(pinned)),
    );
  }

  Future<void> setBlobDownloaded(String id, bool downloaded) {
    return (update(localBlobs)..where((t) => t.id.equals(id))).write(
      LocalBlobsCompanion(isDownloaded: Value(downloaded)),
    );
  }

  Future<List<String>> getAllLocalBlobIds() async {
    final rows = await select(localBlobs).get();
    return rows.map((r) => r.id).toList();
  }

  Future<void> deleteLocalBlob(String id) {
    return (delete(localBlobs)..where((t) => t.id.equals(id))).go();
  }

  Future<void> clearAllData() async {
    await delete(localBlobs).go();
    await delete(encryptedBlocks).go();
    await delete(encryptedNotes).go();
    await delete(syncSettings).go();
    await delete(vaultConfigs).go();
  }
}
