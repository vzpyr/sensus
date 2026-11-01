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

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [VaultConfigs, EncryptedNotes, EncryptedBlocks, SyncSettings],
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(encryptedBlocks);
        await m.createTable(syncSettings);
        await m.addColumn(encryptedNotes, encryptedNotes.deleted);
        await m.addColumn(encryptedNotes, encryptedNotes.blockOrder);
        await m.addColumn(encryptedNotes, encryptedNotes.blockOrderUpdatedAt);
      }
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
          updatedAt: Value(updatedAt),
        ),
      );
      await (update(encryptedBlocks)..where((t) => t.noteId.equals(id))).write(
        EncryptedBlocksCompanion(
          deleted: const Value(true),
          updatedAt: Value(updatedAt),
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
            updatedAt: Value(updatedAt),
          ),
        );
        await (update(
          encryptedBlocks,
        )..where((t) => t.noteId.equals(id))).write(
          EncryptedBlocksCompanion(
            deleted: const Value(true),
            updatedAt: Value(updatedAt),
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

  Future<List<EncryptedBlock>> getAllBlockEntries() {
    return select(encryptedBlocks).get();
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

  Future<void> clearAllData() async {
    await delete(encryptedBlocks).go();
    await delete(encryptedNotes).go();
    await delete(syncSettings).go();
    await delete(vaultConfigs).go();
  }
}
