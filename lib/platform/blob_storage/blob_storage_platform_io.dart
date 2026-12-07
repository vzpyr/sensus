import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../services/blob_storage_service.dart';
import '../../services/chunked_blob_cipher.dart';

class BlobStorageServiceIO implements BlobStorageService {
  static const _uuid = Uuid();
  final ChunkedBlobCipher _cipher = ChunkedBlobCipher();
  Directory? _blobsDir;

  @override
  Future<void> initialize({
    required String vaultId,
    dynamic baseDirectory,
  }) async {
    Directory baseDir;
    if (baseDirectory is Directory) {
      baseDir = baseDirectory;
    } else {
      try {
        baseDir = await getApplicationSupportDirectory();
      } catch (_) {
        baseDir = await getApplicationDocumentsDirectory();
      }
    }

    _blobsDir = Directory('${baseDir.path}/sensus_vaults/$vaultId/blobs');
    if (!await _blobsDir!.exists()) {
      await _blobsDir!.create(recursive: true);
    }
  }

  Directory _getDir() {
    if (_blobsDir == null) {
      throw StateError('BlobStorageService not initialized');
    }
    return _blobsDir!;
  }

  File _getFile(String blobId) {
    return File('${_getDir().path}/$blobId.enc');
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

    final file = _getFile(blobId);
    final tempFile = File('${file.path}.tmp');
    await tempFile.writeAsBytes(encrypted, flush: true);
    await tempFile.rename(file.path);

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
    final file = _getFile(blobId);
    if (!await file.exists()) {
      throw StateError('Blob not found: $blobId');
    }

    final encrypted = await file.readAsBytes();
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
    final file = _getFile(blobId);
    if (!await file.exists()) {
      throw StateError('Blob not found: $blobId');
    }

    final raf = await file.open(mode: FileMode.read);
    try {
      final headerBytes = await raf.read(ChunkedBlobHeader.headerSize);
      final header = await ChunkedBlobHeader.fromEncryptedBytes(
        headerBytes,
        key: key,
      );

      if (start < 0 || end <= start || start >= header.plaintextLength) {
        return Uint8List(0);
      }

      final effectiveEnd = min(end, header.plaintextLength);
      final chunkSize = header.chunkSize;
      final macSize = ChunkedBlobCipher.macSize;
      final numChunks = (header.plaintextLength + chunkSize - 1) ~/ chunkSize;

      final startChunk = start ~/ chunkSize;
      final endChunk = (effectiveEnd - 1) ~/ chunkSize;

      final output = Uint8List(effectiveEnd - start);
      int outputOffset = 0;

      for (int i = startChunk; i <= endChunk; i++) {
        final chunkOffset =
            ChunkedBlobHeader.headerSize + (i * (chunkSize + macSize));
        final chunkStoredSize = i < numChunks - 1
            ? (chunkSize + macSize)
            : (header.plaintextLength - (i * chunkSize) + macSize);

        await raf.setPosition(chunkOffset);
        final encryptedChunkWithMac = await raf.read(chunkStoredSize);

        final decryptedChunk = await _cipher.decryptChunk(
          encryptedChunkWithMac: encryptedChunkWithMac,
          header: header,
          chunkIndex: i,
          key: key,
        );

        final chunkPlaintextStart = i * chunkSize;
        final sliceStart = max(0, start - chunkPlaintextStart);
        final sliceEnd = min(
          decryptedChunk.length,
          effectiveEnd - chunkPlaintextStart,
        );

        final slice = decryptedChunk.sublist(sliceStart, sliceEnd);
        output.setRange(outputOffset, outputOffset + slice.length, slice);
        outputOffset += slice.length;
      }

      return output;
    } finally {
      await raf.close();
    }
  }

  @override
  Future<bool> hasBlob(String blobId) async {
    return _getFile(blobId).exists();
  }

  @override
  Future<int?> getBlobSize(String blobId, {required SecretKey key}) async {
    final file = _getFile(blobId);
    if (!await file.exists()) return null;

    final raf = await file.open(mode: FileMode.read);
    try {
      final headerBytes = await raf.read(ChunkedBlobHeader.headerSize);
      final header = await ChunkedBlobHeader.fromEncryptedBytes(
        headerBytes,
        key: key,
      );
      return header.plaintextLength;
    } catch (_) {
      return null;
    } finally {
      await raf.close();
    }
  }

  @override
  Future<void> deleteBlob(String blobId) async {
    final file = _getFile(blobId);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<void> clearAllBlobs() async {
    final dir = _getDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
      await dir.create(recursive: true);
    }
  }

  @override
  Future<String?> getEncryptedBlobFilePath(String blobId) async {
    final file = _getFile(blobId);
    if (await file.exists()) {
      return file.path;
    }
    return null;
  }

  @override
  Future<void> importEncryptedBlobFile(String blobId, String sourcePath) async {
    final source = File(sourcePath);
    final target = _getFile(blobId);
    await source.copy(target.path);
  }

  @override
  Future<void> writeEncryptedBlobBytes(
    String blobId,
    Uint8List encryptedBytes,
  ) async {
    final file = _getFile(blobId);
    final tempFile = File('${file.path}.tmp');
    await tempFile.writeAsBytes(encryptedBytes, flush: true);
    await tempFile.rename(file.path);
  }

  @override
  Future<Uint8List?> readEncryptedBlobBytes(String blobId) async {
    final file = _getFile(blobId);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  @override
  Future<List<String>> getAllBlobIds() async {
    final dir = _getDir();
    if (!await dir.exists()) return const [];

    final result = <String>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.enc')) {
        final name = entity.uri.pathSegments.last;
        result.add(name.substring(0, name.length - 4));
      }
    }
    return result;
  }
}

BlobStorageService createBlobStorage() => BlobStorageServiceIO();
