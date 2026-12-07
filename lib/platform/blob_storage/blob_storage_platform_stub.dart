import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:uuid/uuid.dart';

import '../../services/blob_storage_service.dart';
import '../../services/chunked_blob_cipher.dart';

class BlobStorageServiceMemory implements BlobStorageService {
  static const _uuid = Uuid();
  final ChunkedBlobCipher _cipher = ChunkedBlobCipher();
  final Map<String, Uint8List> _storage = {};

  @override
  Future<void> initialize({
    required String vaultId,
    dynamic baseDirectory,
  }) async {}

  @override
  Future<String> storeBlob({
    required Uint8List bytes,
    required SecretKey key,
    String? mimeType,
    String? customBlobId,
  }) async {
    final blobId = customBlobId ?? _uuid.v4();
    final encrypted = await _cipher.encryptBytes(plaintext: bytes, key: key);
    _storage[blobId] = encrypted;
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
    final encrypted = _storage[blobId];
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
  Future<bool> hasBlob(String blobId) async => _storage.containsKey(blobId);

  @override
  Future<int?> getBlobSize(String blobId, {required SecretKey key}) async {
    final encrypted = _storage[blobId];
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
    _storage.remove(blobId);
  }

  @override
  Future<void> clearAllBlobs() async {
    _storage.clear();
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
    _storage[blobId] = encryptedBytes;
  }

  @override
  Future<Uint8List?> readEncryptedBlobBytes(String blobId) async =>
      _storage[blobId];

  @override
  Future<List<String>> getAllBlobIds() async => _storage.keys.toList();
}

BlobStorageService createBlobStorage() => BlobStorageServiceMemory();
