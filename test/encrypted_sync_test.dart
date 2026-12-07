import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sensus/database/app_database.dart';
import 'package:sensus/models/note.dart';
import 'package:sensus/models/note_attachment.dart';
import 'package:sensus/models/note_block.dart';
import 'package:sensus/platform/blob_storage/blob_storage_platform_stub.dart';
import 'package:sensus/repositories/encrypted_notes_repository.dart';
import 'package:sensus/services/chunked_blob_cipher.dart';
import 'package:sensus/services/encryption_service.dart';
import 'package:sensus/services/sync_service.dart';
import 'package:sensus/services/vault_identity_service.dart';

class _InMemorySyncServer {
  final Map<String, Map<String, ({String etag, Uint8List payload, int rev})>>
  vaultRecords = {};
  final Map<String, int> vaultRevs = {};
  final Map<String, Map<String, Uint8List>> vaultBlobs = {};
  final List<Map<String, dynamic>> capturedSyncRequests = [];
  final List<String> capturedBlobPaths = [];

  int _etagSeq = 0;

  String _nextEtag() {
    _etagSeq++;
    return 'etag_${_etagSeq}_${_etagSeq * 7919}';
  }

  String _sealCursor(int rev) =>
      base64Url.encode(utf8.encode('sealed:$rev:${rev ^ 0x5A5A}'));

  int? _unsealCursor(String token) {
    if (token.isEmpty) return 0;
    try {
      final decoded = utf8.decode(base64Url.decode(token));
      final parts = decoded.split(':');
      if (parts.length != 3 || parts[0] != 'sealed') return null;
      return int.parse(parts[1]);
    } catch (_) {
      return null;
    }
  }

  http.Client createClient() {
    return MockClient((request) async {
      final segments = request.url.pathSegments;
      if (segments.length == 4 &&
          segments[0] == 'api' &&
          segments[1] == 'v1' &&
          segments[2] == 'vaults') {
        return http.Response('Not found', 404);
      }

      if (segments.length == 5 && segments[4] == 'sync') {
        final vaultId = segments[3];
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        capturedSyncRequests.add(body);

        final sinceStr = body['since'] as String? ?? '';
        var sinceRev = _unsealCursor(sinceStr);
        var currentRev = vaultRevs[vaultId] ?? 0;
        var reset = false;
        if (sinceRev == null || sinceRev > currentRev) {
          sinceRev = 0;
          reset = true;
        }

        final recordsMap = vaultRecords.putIfAbsent(vaultId, () => {});
        final pushed = body['records'] as List<dynamic>? ?? const [];
        final acked = <Map<String, dynamic>>[];
        final acceptedIds = <String>{};
        final conflictedIds = <String>{};

        for (final raw in pushed) {
          final map = raw as Map<String, dynamic>;
          final id = map['id'] as String;
          final baseEtag = map['base_etag'] as String? ?? '';
          final payload = base64Decode(map['payload'] as String);
          final existing = recordsMap[id];
          if (existing == null || existing.etag == baseEtag) {
            currentRev++;
            final newEtag = _nextEtag();
            recordsMap[id] = (etag: newEtag, payload: payload, rev: currentRev);
            acked.add({'id': id, 'etag': newEtag});
            acceptedIds.add(id);
          } else {
            conflictedIds.add(id);
          }
        }
        vaultRevs[vaultId] = currentRev;

        final remoteRecords = <Map<String, dynamic>>[];
        final returnedIds = <String>{};
        for (final entry in recordsMap.entries) {
          if (acceptedIds.contains(entry.key)) continue;
          if (entry.value.rev > sinceRev || conflictedIds.contains(entry.key)) {
            returnedIds.add(entry.key);
            remoteRecords.add({
              'id': entry.key,
              'etag': entry.value.etag,
              'payload': base64Encode(entry.value.payload),
            });
          }
        }

        return http.Response(
          jsonEncode({
            'cursor': _sealCursor(currentRev),
            'reset': reset,
            'acked': acked,
            'records': remoteRecords,
          }),
          200,
        );
      }

      if (segments.length == 6 && segments[4] == 'blobs') {
        final vaultId = segments[3];
        final blobId = segments[5];
        capturedBlobPaths.add(request.url.path);
        final blobs = vaultBlobs.putIfAbsent(vaultId, () => {});
        if (request.method == 'PUT') {
          blobs[blobId] = request.bodyBytes;
          return http.Response(
            jsonEncode({'blob_id': blobId, 'size': request.bodyBytes.length}),
            201,
          );
        }
        if (request.method == 'GET') {
          final data = blobs[blobId];
          if (data == null) return http.Response('Not found', 404);
          return http.Response.bytes(data, 200);
        }
      }

      return http.Response('Unhandled', 404);
    });
  }
}

void main() {
  test('VaultKeyBundle derives distinct subkeys and opaque IDs', () async {
    final encryption = EncryptionService();
    final salt = await encryption.generateSalt('correct-horse-battery-staple');
    final masterKey = await encryption.deriveKey(
      passphrase: 'correct-horse-battery-staple',
      salt: salt,
    );
    final bundle1 = await VaultKeyBundle.derive(masterKey);
    final bundle2 = await VaultKeyBundle.derive(masterKey);

    expect(bundle1.vaultId, bundle2.vaultId);
    expect(bundle1.vaultId.length, 64);

    final noteRecId = await bundle1.noteRecordId('note-1');
    final orderRecId = await bundle1.orderRecordId('note-1');
    final blockRecId = await bundle1.blockRecordId('note-1');
    final blobRecId = await bundle1.remoteBlobId('note-1');

    expect(
      {noteRecId, orderRecId, blockRecId, blobRecId}.length,
      4,
      reason: 'All scoped record/blob IDs must be domain-separated',
    );
    expect(noteRecId.contains('note-1'), isFalse);
  });

  test('sealRecord pads to buckets and binds AAD', () async {
    final encryption = EncryptionService();
    final key = SecretKey(List.filled(32, 7));

    final sealedShort = await encryption.sealRecord(
      data: {'k': 'n', 'd': true},
      key: key,
      aad: utf8.encode('vault1:rec1'),
    );
    final sealedMedium = await encryption.sealRecord(
      data: {'k': 'n', 'd': false, 't': 'Secret note title', 'f': 'archive'},
      key: key,
      aad: utf8.encode('vault1:rec1'),
    );

    expect(
      sealedShort.length,
      EncryptionService.nonceLength + 256 + EncryptionService.macLength,
    );
    expect(sealedShort.length, sealedMedium.length);

    final opened = await encryption.openRecord(
      payload: sealedMedium,
      key: key,
      aad: utf8.encode('vault1:rec1'),
    );
    expect(opened['t'], 'Secret note title');

    await expectLater(
      () => encryption.openRecord(
        payload: sealedMedium,
        key: key,
        aad: utf8.encode('vault1:rec2'),
      ),
      throwsA(anything),
    );
  });

  test('ChunkedBlobCipher encrypts header and binds chunks with AAD', () async {
    final cipher = ChunkedBlobCipher();
    final key = SecretKey(List.filled(32, 9));
    final plaintext = Uint8List.fromList(
      List.generate(300 * 1024, (i) => i % 251),
    );

    final encrypted = await cipher.encryptBytes(plaintext: plaintext, key: key);

    expect(encrypted.sublist(0, 4), isNot(equals([0x53, 0x4E, 0x53, 0x42])));
    final decrypted = await cipher.decryptBytes(
      ciphertext: encrypted,
      key: key,
    );
    expect(decrypted, plaintext);

    final header = await ChunkedBlobHeader.fromEncryptedBytes(
      encrypted.sublist(0, ChunkedBlobHeader.headerSize),
      key: key,
    );
    expect(header.plaintextLength, plaintext.length);

    await expectLater(
      () => cipher.decryptBytes(
        ciphertext: encrypted.sublist(0, encrypted.length - 1),
        key: key,
      ),
      throwsA(anything),
    );

    final tampered = Uint8List.fromList(encrypted);
    tampered[ChunkedBlobHeader.headerSize + 10] ^= 0xFF;
    await expectLater(
      () => cipher.decryptBytes(ciphertext: tampered, key: key),
      throwsA(anything),
    );
  });

  test(
    'End-to-end encrypted sync hides all metadata on wire and local DB',
    () async {
      final server = _InMemorySyncServer();
      final encryption = EncryptionService();
      final salt = await encryption.generateSalt('shared-vault-passphrase');
      final masterKey = await encryption.deriveKey(
        passphrase: 'shared-vault-passphrase',
        salt: salt,
      );
      final keyBundle = await VaultKeyBundle.derive(masterKey);

      final dbA = AppDatabase(NativeDatabase.memory());
      final blobA = BlobStorageServiceMemory();
      await blobA.initialize(vaultId: keyBundle.vaultId);
      final repoA = await EncryptedNotesRepository.load(
        database: dbA,
        encryptionService: encryption,
        secretKey: masterKey,
        keyBundle: keyBundle,
        blobStorage: blobA,
      );
      final syncA = SyncService(
        database: dbA,
        encryptionService: encryption,
        keyBundle: keyBundle,
        blobStorage: blobA,
        httpClient: server.createClient(),
        onRemoteChangesApplied: repoA.reloadFromDatabase,
      );
      repoA.syncService = syncA;
      await syncA.configure(
        serverUrl: 'https://sync.example.com',
        serverToken: 'super-secret-bearer',
        isEnabled: true,
        autoSync: false,
        periodic: false,
      );

      final attachmentBytes = Uint8List.fromList(utf8.encode('hello-blob'));
      final blobId = await repoA.storeBlob(
        attachmentBytes,
        mimeType: 'text/plain',
      );

      final createdAt = DateTime.utc(2026, 5, 1, 10, 30);
      final updatedAt = DateTime.utc(2026, 5, 2, 14, 45);
      final trashedAt = DateTime.utc(2026, 5, 2, 14, 45);
      final noteId = 'secret-note-uuid-1234';
      final blockTextId = 'secret-block-text-1';
      final blockAttId = 'secret-block-att-2';

      await repoA.saveNote(
        Note(
          id: noteId,
          title: 'Top secret title',
          folder: NoteFolder.trash,
          createdAt: createdAt,
          updatedAt: updatedAt,
          trashedAt: trashedAt,
          isPinned: true,
          labels: const ['confidential'],
          blocks: [
            NoteBlock.text(id: blockTextId, text: 'Body text secret'),
            NoteBlock.attachment(
              id: blockAttId,
              attachment: NoteAttachment(
                id: 'att-1',
                name: 'secret.txt',
                blobId: blobId,
                type: AttachmentType.file,
                mimeType: 'text/plain',
                sizeBytes: attachmentBytes.length,
              ),
            ),
          ],
        ),
      );

      final pushedOk = await syncA.syncNow();
      expect(pushedOk, isTrue);

      final wireJson = jsonEncode(server.capturedSyncRequests);
      expect(wireJson.contains(noteId), isFalse);
      expect(wireJson.contains(blockTextId), isFalse);
      expect(wireJson.contains(blockAttId), isFalse);
      expect(wireJson.contains('trash'), isFalse);
      expect(wireJson.contains('Top secret title'), isFalse);
      expect(wireJson.contains('Body text secret'), isFalse);
      expect(
        wireJson.contains(createdAt.microsecondsSinceEpoch.toString()),
        isFalse,
      );
      expect(
        wireJson.contains(updatedAt.microsecondsSinceEpoch.toString()),
        isFalse,
      );

      for (final blobPath in server.capturedBlobPaths) {
        expect(blobPath.contains(blobId), isFalse);
      }

      final rawSettingsPayload = await dbA.getSyncSettingsPayload();
      expect(rawSettingsPayload, isNotNull);
      final settingsText = utf8.decode(
        rawSettingsPayload!,
        allowMalformed: true,
      );
      expect(settingsText.contains('sync.example.com'), isFalse);
      expect(settingsText.contains('super-secret-bearer'), isFalse);
      expect(settingsText.contains('sealed:'), isFalse);

      final rawNotes = await dbA.getAllNoteEntries();
      expect(rawNotes.length, 1);
      expect(rawNotes.first.id, isNot(noteId));
      expect(
        utf8
            .decode(rawNotes.first.payload, allowMalformed: true)
            .contains('trash'),
        isFalse,
      );
      expect(
        utf8
            .decode(rawNotes.first.orderPayload, allowMalformed: true)
            .contains(blockTextId),
        isFalse,
      );

      final dbB = AppDatabase(NativeDatabase.memory());
      final blobB = BlobStorageServiceMemory();
      await blobB.initialize(vaultId: keyBundle.vaultId);
      final repoB = await EncryptedNotesRepository.load(
        database: dbB,
        encryptionService: encryption,
        secretKey: masterKey,
        keyBundle: keyBundle,
        blobStorage: blobB,
      );
      final syncB = SyncService(
        database: dbB,
        encryptionService: encryption,
        keyBundle: keyBundle,
        blobStorage: blobB,
        httpClient: server.createClient(),
        onRemoteChangesApplied: repoB.reloadFromDatabase,
      );
      repoB.syncService = syncB;
      await syncB.configure(
        serverUrl: 'https://sync.example.com',
        serverToken: 'super-secret-bearer',
        isEnabled: true,
        autoSync: false,
        periodic: false,
      );

      final pulledOk = await syncB.syncNow();
      expect(pulledOk, isTrue);

      final notesB = repoB.getAllNotes();
      expect(notesB.length, 1);
      final syncedNote = notesB.first;
      expect(syncedNote.id, noteId);
      expect(syncedNote.title, 'Top secret title');
      expect(syncedNote.folder, NoteFolder.trash);
      expect(syncedNote.createdAt, createdAt);
      expect(syncedNote.updatedAt, updatedAt);
      expect(syncedNote.trashedAt, trashedAt);
      expect(syncedNote.isPinned, isTrue);
      expect(syncedNote.labels, ['confidential']);
      expect(syncedNote.blocks.map((b) => b.id).toList(), [
        blockTextId,
        blockAttId,
      ]);

      final downloadedBlob = await repoB.readBlobBytes(blobId);
      expect(downloadedBlob, attachmentBytes);

      final t1 = DateTime.utc(2026, 5, 3, 10, 0);
      final t2 = DateTime.utc(2026, 5, 3, 11, 0);

      await repoB.saveNote(
        syncedNote.copyWith(title: 'Newer Device B Title', updatedAt: t2),
      );
      expect(await syncB.syncNow(), isTrue);

      await repoA.saveNote(
        repoA.getAllNotes().first.copyWith(
          title: 'Stale Device A Title',
          updatedAt: t1,
        ),
      );
      expect(await syncA.syncNow(), isTrue);

      expect(repoA.getAllNotes().first.title, 'Newer Device B Title');
      expect(repoB.getAllNotes().first.title, 'Newer Device B Title');

      await repoA.saveNote(
        repoA.getAllNotes().first.copyWith(
          title: 'Winning Device A Title',
          updatedAt: DateTime.utc(2026, 5, 3, 12, 0),
        ),
      );
      expect(await syncA.syncNow(), isTrue);
      expect(await syncB.syncNow(), isTrue);
      expect(repoB.getAllNotes().first.title, 'Winning Device A Title');

      await repoB.deleteNote(noteId);
      expect(await syncB.syncNow(), isTrue);
      expect(await syncA.syncNow(), isTrue);
      expect(repoA.getAllNotes(), isEmpty);
      expect(repoB.getAllNotes(), isEmpty);

      syncA.dispose();
      syncB.dispose();
      await dbA.close();
      await dbB.close();
    },
  );
}
