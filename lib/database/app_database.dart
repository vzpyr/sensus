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
  BlobColumn get nonce => blob()();
  BlobColumn get ciphertext => blob()();
  BlobColumn get mac => blob()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [VaultConfigs, EncryptedNotes])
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
          ..where((t) => t.folder.equals(folder))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<List<EncryptedNote>> getAllNotes() {
    return (select(
      encryptedNotes,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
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
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<void> deleteNoteEntry(String id) {
    return (delete(encryptedNotes)..where((t) => t.id.equals(id))).go();
  }

  Future<void> deleteNotesEntries(List<String> ids) {
    return (delete(encryptedNotes)..where((t) => t.id.isIn(ids))).go();
  }

  Future<void> clearAllData() async {
    await delete(encryptedNotes).go();
    await delete(vaultConfigs).go();
  }
}
