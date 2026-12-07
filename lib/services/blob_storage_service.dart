import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

abstract class BlobStorageService {
  Future<void> initialize({required String vaultId, dynamic baseDirectory});

  Future<String> storeBlob({
    required Uint8List bytes,
    required SecretKey key,
    String? mimeType,
    String? customBlobId,
  });

  Future<String> storeBlobStream({
    required Stream<List<int>> stream,
    required int totalBytes,
    required SecretKey key,
    String? mimeType,
    String? customBlobId,
  });

  Future<Uint8List> readBlobBytes(String blobId, {required SecretKey key});

  Future<Stream<List<int>>> readBlobStream(
    String blobId, {
    required SecretKey key,
  });

  Future<Uint8List> readBlobRange(
    String blobId, {
    required int start,
    required int end,
    required SecretKey key,
  });

  Future<bool> hasBlob(String blobId);

  Future<int?> getBlobSize(String blobId, {required SecretKey key});

  Future<void> deleteBlob(String blobId);

  Future<void> clearAllBlobs();

  Future<String?> getEncryptedBlobFilePath(String blobId);

  Future<void> importEncryptedBlobFile(String blobId, String sourcePath);

  Future<void> writeEncryptedBlobBytes(String blobId, Uint8List encryptedBytes);

  Future<Uint8List?> readEncryptedBlobBytes(String blobId);

  Future<List<String>> getAllBlobIds();
}
