import 'dart:async';
import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:uuid/uuid.dart';
import 'package:web/web.dart' as web;

import '../../services/blob_storage_service.dart';
import '../../services/chunked_blob_cipher.dart';

class BlobStorageServiceWeb implements BlobStorageService {
  static const _uuid = Uuid();
  final ChunkedBlobCipher _cipher = ChunkedBlobCipher();
  final Map<String, Uint8List> _memoryFallback = {};
  String _vaultId = 'default';
  web.IDBDatabase? _db;

  @override
  Future<void> initialize({
    required String vaultId,
    dynamic baseDirectory,
  }) async {
    _vaultId = vaultId;
    _db = null;
    await _getDb();
  }

  Future<web.IDBDatabase?> _getDb() async {
    if (_db != null) return _db;
    try {
      final completer = Completer<web.IDBDatabase?>();
      final dbName = 'sensus_blobs_$_vaultId';
      final request = web.window.indexedDB.open(dbName, 1);
      request.onupgradeneeded = ((web.IDBVersionChangeEvent event) {
        final db = request.result as web.IDBDatabase;
        if (!db.objectStoreNames.contains('blobs')) {
          db.createObjectStore('blobs');
        }
      }).toJS;
      request.onsuccess = ((web.Event event) {
        final db = request.result as web.IDBDatabase;
        _db = db;
        completer.complete(db);
      }).toJS;
      request.onerror = ((web.Event event) {
        completer.complete(null);
      }).toJS;
      return await completer.future;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> storeBlob({
    required Uint8List bytes,
    required SecretKey key,
    String? mimeType,
    String? customBlobId,
  }) async {
    final blobId = customBlobId ?? _uuid.v4();
    final encrypted = await _cipher.encryptBytes(plaintext: bytes, key: key);
    await writeEncryptedBlobBytes(blobId, encrypted);
    return blobId;
  }

  @override
  Future<String> storeBlobStream({
    required Stream<List<int>> stream,
    required int totalBytes,
    required SecretKey key,
    String? mimeType,
    String? customBlobId,
  }) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      builder.add(chunk);
    }
    return storeBlob(
      bytes: builder.takeBytes(),
      key: key,
      mimeType: mimeType,
      customBlobId: customBlobId,
    );
  }

  @override
  Future<Uint8List> readBlobBytes(
    String blobId, {
    required SecretKey key,
  }) async {
    final encrypted = await readEncryptedBlobBytes(blobId);
    if (encrypted == null) {
      throw StateError('Blob not found: $blobId');
    }
    return _cipher.decryptBytes(ciphertext: encrypted, key: key);
  }

  @override
  Future<Stream<List<int>>> readBlobStream(
    String blobId, {
    required SecretKey key,
  }) async {
    final bytes = await readBlobBytes(blobId, key: key);
    return Stream.value(bytes);
  }

  @override
  Future<Uint8List> readBlobRange(
    String blobId, {
    required int start,
    required int end,
    required SecretKey key,
  }) async {
    final full = await readBlobBytes(blobId, key: key);
    if (start < 0 || end <= start || start >= full.length) {
      return Uint8List(0);
    }
    return full.sublist(start, min(end, full.length));
  }

  @override
  Future<bool> hasBlob(String blobId) async {
    if (_memoryFallback.containsKey(blobId)) return true;
    final db = await _getDb();
    if (db == null) return false;
    try {
      final tx = db.transaction('blobs'.toJS, 'readonly');
      final store = tx.objectStore('blobs');
      final req = store.getKey(blobId.toJS);
      final completer = Completer<bool>();
      req.onsuccess = ((web.Event _) {
        completer.complete(!req.result.isUndefinedOrNull);
      }).toJS;
      req.onerror = ((web.Event _) {
        completer.complete(false);
      }).toJS;
      return await completer.future;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<int?> getBlobSize(String blobId, {required SecretKey key}) async {
    final encrypted = await readEncryptedBlobBytes(blobId);
    if (encrypted == null || encrypted.length < ChunkedBlobHeader.headerSize) {
      return null;
    }
    try {
      final header = await ChunkedBlobHeader.fromEncryptedBytes(
        encrypted.sublist(0, ChunkedBlobHeader.headerSize),
        key: key,
      );
      return header.plaintextLength;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteBlob(String blobId) async {
    _memoryFallback.remove(blobId);
    final db = await _getDb();
    if (db == null) return;
    try {
      final tx = db.transaction('blobs'.toJS, 'readwrite');
      final store = tx.objectStore('blobs');
      final req = store.delete(blobId.toJS);
      final completer = Completer<void>();
      req.onsuccess = ((web.Event _) {
        completer.complete();
      }).toJS;
      req.onerror = ((web.Event _) {
        completer.complete();
      }).toJS;
      await completer.future;
    } catch (_) {}
  }

  @override
  Future<void> clearAllBlobs() async {
    _memoryFallback.clear();
    final db = await _getDb();
    if (db == null) return;
    try {
      final tx = db.transaction('blobs'.toJS, 'readwrite');
      final store = tx.objectStore('blobs');
      final req = store.clear();
      final completer = Completer<void>();
      req.onsuccess = ((web.Event _) {
        completer.complete();
      }).toJS;
      req.onerror = ((web.Event _) {
        completer.complete();
      }).toJS;
      await completer.future;
    } catch (_) {}
  }

  @override
  Future<String?> getEncryptedBlobFilePath(String blobId) async => null;

  @override
  Future<void> importEncryptedBlobFile(
    String blobId,
    String sourcePath,
  ) async {}

  @override
  Future<void> writeEncryptedBlobBytes(
    String blobId,
    Uint8List encryptedBytes,
  ) async {
    _memoryFallback[blobId] = encryptedBytes;
    final db = await _getDb();
    if (db == null) return;
    try {
      final tx = db.transaction('blobs'.toJS, 'readwrite');
      final store = tx.objectStore('blobs');
      final req = store.put(encryptedBytes.toJS, blobId.toJS);
      final completer = Completer<void>();
      req.onsuccess = ((web.Event _) {
        completer.complete();
      }).toJS;
      req.onerror = ((web.Event _) {
        completer.complete();
      }).toJS;
      await completer.future;
    } catch (_) {}
  }

  @override
  Future<Uint8List?> readEncryptedBlobBytes(String blobId) async {
    final cached = _memoryFallback[blobId];
    if (cached != null) return cached;

    final db = await _getDb();
    if (db == null) return null;
    try {
      final tx = db.transaction('blobs'.toJS, 'readonly');
      final store = tx.objectStore('blobs');
      final req = store.get(blobId.toJS);
      final completer = Completer<Uint8List?>();
      req.onsuccess = ((web.Event _) {
        final res = req.result;
        if (res.isUndefinedOrNull) {
          completer.complete(null);
        } else {
          final uint8Array = res as JSUint8Array;
          final bytes = uint8Array.toDart;
          _memoryFallback[blobId] = bytes;
          completer.complete(bytes);
        }
      }).toJS;
      req.onerror = ((web.Event _) {
        completer.complete(null);
      }).toJS;
      return await completer.future;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<String>> getAllBlobIds() async {
    final ids = <String>{..._memoryFallback.keys};
    final db = await _getDb();
    if (db == null) return ids.toList();
    try {
      final tx = db.transaction('blobs'.toJS, 'readonly');
      final store = tx.objectStore('blobs');
      final req = store.getAllKeys();
      final completer = Completer<List<String>>();
      req.onsuccess = ((web.Event _) {
        final res = req.result;
        if (!res.isUndefinedOrNull) {
          final jsArray = res as JSArray<JSAny?>;
          final dartList = jsArray.toDart;
          for (final item in dartList) {
            if (item != null && !item.isUndefinedOrNull) {
              ids.add((item as JSString).toDart);
            }
          }
        }
        completer.complete(ids.toList());
      }).toJS;
      req.onerror = ((web.Event _) {
        completer.complete(ids.toList());
      }).toJS;
      return await completer.future;
    } catch (_) {
      return ids.toList();
    }
  }
}

BlobStorageService createBlobStorage() => BlobStorageServiceWeb();
