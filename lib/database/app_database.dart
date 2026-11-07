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
  TextColumn get folder => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BlobColumn get nonce => blob()();
  BlobColumn get ciphertext => blob()();
  BlobColumn get mac => blob()();
  TextColumn get blockOrder => text().withDefault(const Constant('[]'))();
  DateTimeColumn get blockOrderUpdatedAt =>
      dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();
  DateTimeColumn get trashedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class EncryptedBlocks extends Table {
  TextColumn get id => text()();
  TextColumn get noteId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BlobColumn get nonce => blob()();
  BlobColumn get ciphertext => blob()();
  BlobColumn get mac => blob()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class SyncSettings extends Table {
  TextColumn get id => text()();
  TextColumn get serverUrl => text().withDefault(const Constant(''))();
  TextColumn get serverToken => text().withDefault(const Constant(''))();
  IntColumn get lastCursor => integer().withDefault(const Constant(0))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  IntColumn get autoDownloadThresholdBytes =>
      integer().withDefault(const Constant(10 * 1024 * 1024))();
  IntColumn get maxCacheBytes =>
      integer().withDefault(const Constant(1024 * 1024 * 1024))();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalBlobs extends Table {
  TextColumn get id => text()();
  IntColumn get sizeBytes => integer()();
  TextColumn get mimeType => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get lastAccessedAt => dateTime().nullable()();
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
        'CREATE INDEX IF NOT EXISTS idx_notes_folder ON encrypted_notes (folder, deleted);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_notes_dirty ON encrypted_notes (is_dirty);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_notes_updated ON encrypted_notes (updated_at);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_notes_trashed ON encrypted_notes (trashed_at);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_blocks_note ON encrypted_blocks (note_id, deleted);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_blocks_dirty ON encrypted_blocks (is_dirty);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_blocks_updated ON encrypted_blocks (updated_at);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_blobs_uploaded ON local_blobs (is_uploaded);',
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

  Future<List<EncryptedNote>> getNotesByFolder(String folder) {
    return (select(encryptedNotes)
          ..where((t) => t.folder.equals(folder) & t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<List<EncryptedNote>> getAllNotes() {
    return (select(encryptedNotes)
          ..where((t) => t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<List<EncryptedNote>> getAllNoteEntries() {
    return (select(
      encryptedNotes,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
  }

  Future<List<EncryptedNote>> getDirtyNotes() {
    return (select(encryptedNotes)..where((t) => t.isDirty.equals(true))).get();
  }

  Future<EncryptedNote?> getNoteById(String id) {
    return (select(
      encryptedNotes,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> saveNoteEntry(EncryptedNotesCompanion note) {
    return into(encryptedNotes).insertOnConflictUpdate(note);
  }

  Future<void> updateNotesFolder(
    List<String> ids,
    String folder,
    DateTime updatedAt,
  ) {
    return (update(encryptedNotes)..where((t) => t.id.isIn(ids))).write(
      EncryptedNotesCompanion(
        folder: Value(folder),
        updatedAt: Value(updatedAt.toUtc()),
        isDirty: const Value(true),
      ),
    );
  }

  Future<void> deleteNoteEntry(String id, {bool tombstone = true}) async {
    if (tombstone) {
      final existing = await getNoteById(id);
      final now = DateTime.now().toUtc();
      final updatedAt =
          existing != null &&
              (existing.updatedAt.isAfter(now) ||
                  existing.updatedAt.isAtSameMomentAs(now))
          ? existing.updatedAt.add(const Duration(milliseconds: 1)).toUtc()
          : now;
      await (update(encryptedNotes)..where((t) => t.id.equals(id))).write(
        EncryptedNotesCompanion(
          deleted: const Value(true),
          trashedAt: const Value(null),
          updatedAt: Value(updatedAt),
          isDirty: const Value(true),
        ),
      );
      await (update(encryptedBlocks)..where((t) => t.noteId.equals(id))).write(
        EncryptedBlocksCompanion(
          deleted: const Value(true),
          updatedAt: Value(updatedAt),
          isDirty: const Value(true),
        ),
      );
      return;
    }
    await (delete(encryptedBlocks)..where((t) => t.noteId.equals(id))).go();
    await (delete(encryptedNotes)..where((t) => t.id.equals(id))).go();
  }

  Future<void> deleteNotesEntries(
    List<String> ids, {
    bool tombstone = true,
  }) async {
    if (ids.isEmpty) return;
    if (tombstone) {
      final now = DateTime.now().toUtc();
      for (final id in ids) {
        final existing = await getNoteById(id);
        final updatedAt =
            existing != null &&
                (existing.updatedAt.isAfter(now) ||
                    existing.updatedAt.isAtSameMomentAs(now))
            ? existing.updatedAt.add(const Duration(milliseconds: 1)).toUtc()
            : now;
        await (update(encryptedNotes)..where((t) => t.id.equals(id))).write(
          EncryptedNotesCompanion(
            deleted: const Value(true),
            trashedAt: const Value(null),
            updatedAt: Value(updatedAt),
            isDirty: const Value(true),
          ),
        );
        await (update(
          encryptedBlocks,
        )..where((t) => t.noteId.equals(id))).write(
          EncryptedBlocksCompanion(
            deleted: const Value(true),
            updatedAt: Value(updatedAt),
            isDirty: const Value(true),
          ),
        );
      }
      return;
    }
    await (delete(encryptedBlocks)..where((t) => t.noteId.isIn(ids))).go();
    await (delete(encryptedNotes)..where((t) => t.id.isIn(ids))).go();
  }

  Future<List<EncryptedBlock>> getBlocksForNote(String noteId) {
    return (select(encryptedBlocks)
          ..where((t) => t.noteId.equals(noteId) & t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.updatedAt)]))
        .get();
  }

  Future<List<EncryptedBlock>> getActiveBlocks() {
    return (select(encryptedBlocks)
          ..where((t) => t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.updatedAt)]))
        .get();
  }

  Future<List<EncryptedBlock>> getAllBlockEntries() {
    return select(encryptedBlocks).get();
  }

  Future<List<EncryptedBlock>> getDirtyBlocks() {
    return (select(
      encryptedBlocks,
    )..where((t) => t.isDirty.equals(true))).get();
  }

  Future<EncryptedBlock?> getBlockById(String id) {
    return (select(
      encryptedBlocks,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> saveBlockEntry(EncryptedBlocksCompanion block) {
    return into(encryptedBlocks).insertOnConflictUpdate(block);
  }

  Future<void> saveBlockEntries(List<EncryptedBlocksCompanion> blocks) {
    return batch((b) {
      b.insertAllOnConflictUpdate(encryptedBlocks, blocks);
    });
  }

  Future<void> markNotesCleanIfMatching(
    Map<String, DateTime> idToUpdatedAt,
  ) async {
    if (idToUpdatedAt.isEmpty) return;
    await batch((b) {
      for (final entry in idToUpdatedAt.entries) {
        b.update(
          encryptedNotes,
          const EncryptedNotesCompanion(isDirty: Value(false)),
          where: (t) =>
              t.id.equals(entry.key) & t.updatedAt.equals(entry.value.toUtc()),
        );
      }
    });
  }

  Future<void> markBlocksCleanIfMatching(
    Map<String, DateTime> idToUpdatedAt,
  ) async {
    if (idToUpdatedAt.isEmpty) return;
    await batch((b) {
      for (final entry in idToUpdatedAt.entries) {
        b.update(
          encryptedBlocks,
          const EncryptedBlocksCompanion(isDirty: Value(false)),
          where: (t) =>
              t.id.equals(entry.key) & t.updatedAt.equals(entry.value.toUtc()),
        );
      }
    });
  }

  Future<void> markAllDirty() async {
    await update(encryptedNotes)
        .write(const EncryptedNotesCompanion(isDirty: Value(true)));
    await update(encryptedBlocks)
        .write(const EncryptedBlocksCompanion(isDirty: Value(true)));
    await update(localBlobs)
        .write(const LocalBlobsCompanion(isUploaded: Value(false)));
  }

  Future<void> deleteBlockEntry(String id, {bool tombstone = true}) async {
    if (tombstone) {
      final existing = await getBlockById(id);
      final now = DateTime.now().toUtc();
      final updatedAt =
          existing != null &&
              (existing.updatedAt.isAfter(now) ||
                  existing.updatedAt.isAtSameMomentAs(now))
          ? existing.updatedAt.add(const Duration(milliseconds: 1)).toUtc()
          : now;
      await (update(encryptedBlocks)..where((t) => t.id.equals(id))).write(
        EncryptedBlocksCompanion(
          deleted: const Value(true),
          updatedAt: Value(updatedAt),
          isDirty: const Value(true),
        ),
      );
      return;
    }
    await (delete(encryptedBlocks)..where((t) => t.id.equals(id))).go();
  }

  Future<SyncSetting?> getSyncSettings() {
    return (select(
      syncSettings,
    )..where((t) => t.id.equals('default'))).getSingleOrNull();
  }

  Future<void> saveSyncSettings(SyncSettingsCompanion settings) {
    return into(syncSettings).insertOnConflictUpdate(settings);
  }

  Future<LocalBlob?> getLocalBlob(String id) {
    return (select(
      localBlobs,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> saveLocalBlob(LocalBlobsCompanion blob) {
    return into(localBlobs).insertOnConflictUpdate(blob);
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
    return (select(localBlobs)
          ..where((t) => t.isDownloaded.equals(true) & t.isPinned.equals(false))
          ..orderBy([
            (t) => OrderingTerm(
              expression: t.lastAccessedAt,
              mode: OrderingMode.asc,
              nulls: NullsOrder.first,
            ),
          ]))
        .get();
  }

  Future<void> updateBlobAccessTime(String id, DateTime time) {
    return (update(localBlobs)..where((t) => t.id.equals(id))).write(
      LocalBlobsCompanion(lastAccessedAt: Value(time.toUtc())),
    );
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
