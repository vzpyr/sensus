import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

class ChunkedBlobHeader {
  static const List<int> magicBytes = [0x53, 0x4E, 0x53, 0x42];
  static const int version = 1;
  static const int headerSize = 32;

  final int chunkSize;
  final int plaintextLength;
  final Uint8List baseNonce;

  const ChunkedBlobHeader({
    required this.chunkSize,
    required this.plaintextLength,
    required this.baseNonce,
  });

  Uint8List toBytes() {
    final bytes = Uint8List(headerSize);
    final data = ByteData.sublistView(bytes);

    bytes.setRange(0, 4, magicBytes);
    bytes[4] = version;
    bytes[5] = 0;
    bytes[6] = 0;
    bytes[7] = 0;
    data.setUint32(8, chunkSize, Endian.big);
    final high = (plaintextLength >> 32) & 0xFFFFFFFF;
    final low = plaintextLength & 0xFFFFFFFF;
    data.setUint32(12, high, Endian.big);
    data.setUint32(16, low, Endian.big);
    bytes.setRange(20, 32, baseNonce);

    return bytes;
  }

  factory ChunkedBlobHeader.fromBytes(Uint8List bytes) {
    if (bytes.length < headerSize) {
      throw const FormatException('Invalid header size');
    }

    if (bytes[0] != magicBytes[0] ||
        bytes[1] != magicBytes[1] ||
        bytes[2] != magicBytes[2] ||
        bytes[3] != magicBytes[3]) {
      throw const FormatException('Invalid magic bytes');
    }

    final ver = bytes[4];
    if (ver != version) {
      throw FormatException('Unsupported version: $ver');
    }

    final data = ByteData.sublistView(bytes);
    final chunkSize = data.getUint32(8, Endian.big);
    final high = data.getUint32(12, Endian.big);
    final low = data.getUint32(16, Endian.big);
    final plaintextLength = (high << 32) | low;
    final baseNonce = Uint8List.fromList(bytes.sublist(20, 32));

    return ChunkedBlobHeader(
      chunkSize: chunkSize,
      plaintextLength: plaintextLength,
      baseNonce: baseNonce,
    );
  }
}

class ChunkedBlobCipher {
  static const int defaultChunkSize = 256 * 1024;
  static const int macSize = 16;
  static const int nonceSize = 12;

  final AesGcm _algorithm = AesGcm.with256bits();
  final Random _secureRandom = Random.secure();

  Uint8List generateBaseNonce() {
    final nonce = Uint8List(nonceSize);
    for (int i = 0; i < nonceSize; i++) {
      nonce[i] = _secureRandom.nextInt(256);
    }
    return nonce;
  }

  Uint8List deriveChunkNonce(Uint8List baseNonce, int chunkIndex) {
    final nonce = Uint8List.fromList(baseNonce);
    nonce[8] ^= (chunkIndex >> 24) & 0xFF;
    nonce[9] ^= (chunkIndex >> 16) & 0xFF;
    nonce[10] ^= (chunkIndex >> 8) & 0xFF;
    nonce[11] ^= chunkIndex & 0xFF;
    return nonce;
  }

  Future<Uint8List> encryptBytes({
    required Uint8List plaintext,
    required SecretKey key,
    int chunkSize = defaultChunkSize,
  }) async {
    if (kIsWeb || plaintext.length < 64 * 1024) {
      return _encryptInternal(plaintext, key, chunkSize);
    }
    final keyBytes = Uint8List.fromList(await key.extractBytes());
    return Isolate.run(() async {
      final cipher = ChunkedBlobCipher();
      return cipher._encryptInternal(plaintext, SecretKey(keyBytes), chunkSize);
    });
  }

  Future<Uint8List> _encryptInternal(
    Uint8List plaintext,
    SecretKey key,
    int chunkSize,
  ) async {
    final baseNonce = generateBaseNonce();
    final header = ChunkedBlobHeader(
      chunkSize: chunkSize,
      plaintextLength: plaintext.length,
      baseNonce: baseNonce,
    );

    final numChunks = plaintext.isEmpty
        ? 0
        : ((plaintext.length + chunkSize - 1) ~/ chunkSize);

    final totalCiphertextSize =
        ChunkedBlobHeader.headerSize + plaintext.length + (numChunks * macSize);

    final result = Uint8List(totalCiphertextSize);
    result.setRange(0, ChunkedBlobHeader.headerSize, header.toBytes());

    int writeOffset = ChunkedBlobHeader.headerSize;
    for (int i = 0; i < numChunks; i++) {
      final chunkStart = i * chunkSize;
      final chunkEnd = min(chunkStart + chunkSize, plaintext.length);
      final chunkPlaintext = plaintext.sublist(chunkStart, chunkEnd);

      final chunkNonce = deriveChunkNonce(baseNonce, i);
      final secretBox = await _algorithm.encrypt(
        chunkPlaintext,
        secretKey: key,
        nonce: chunkNonce,
      );

      result.setRange(
        writeOffset,
        writeOffset + secretBox.cipherText.length,
        secretBox.cipherText,
      );
      writeOffset += secretBox.cipherText.length;

      result.setRange(
        writeOffset,
        writeOffset + secretBox.mac.bytes.length,
        secretBox.mac.bytes,
      );
      writeOffset += secretBox.mac.bytes.length;
    }

    return result;
  }

  Future<Uint8List> decryptBytes({
    required Uint8List ciphertext,
    required SecretKey key,
  }) async {
    if (kIsWeb || ciphertext.length < 64 * 1024) {
      return _decryptInternal(ciphertext, key);
    }
    final keyBytes = Uint8List.fromList(await key.extractBytes());
    return Isolate.run(() async {
      final cipher = ChunkedBlobCipher();
      return cipher._decryptInternal(ciphertext, SecretKey(keyBytes));
    });
  }

  Future<Uint8List> _decryptInternal(
    Uint8List ciphertext,
    SecretKey key,
  ) async {
    if (ciphertext.length < ChunkedBlobHeader.headerSize) {
      throw const FormatException('Ciphertext too short for header');
    }

    final header = ChunkedBlobHeader.fromBytes(
      ciphertext.sublist(0, ChunkedBlobHeader.headerSize),
    );

    final plaintext = Uint8List(header.plaintextLength);
    if (header.plaintextLength == 0) {
      return plaintext;
    }

    final chunkSize = header.chunkSize;
    final numChunks = (header.plaintextLength + chunkSize - 1) ~/ chunkSize;

    int readOffset = ChunkedBlobHeader.headerSize;
    int writeOffset = 0;

    for (int i = 0; i < numChunks; i++) {
      final chunkPlaintextLen = min(
        chunkSize,
        header.plaintextLength - (i * chunkSize),
      );
      final chunkCiphertextLen = chunkPlaintextLen;

      final chunkCiphertext = ciphertext.sublist(
        readOffset,
        readOffset + chunkCiphertextLen,
      );
      readOffset += chunkCiphertextLen;

      final chunkMac = ciphertext.sublist(readOffset, readOffset + macSize);
      readOffset += macSize;

      final chunkNonce = deriveChunkNonce(header.baseNonce, i);
      final secretBox = SecretBox(
        chunkCiphertext,
        nonce: chunkNonce,
        mac: Mac(chunkMac),
      );

      final decrypted = await _algorithm.decrypt(secretBox, secretKey: key);
      plaintext.setRange(
        writeOffset,
        writeOffset + decrypted.length,
        decrypted,
      );
      writeOffset += decrypted.length;
    }

    return plaintext;
  }

  Future<Uint8List> decryptChunk({
    required Uint8List encryptedChunkWithMac,
    required ChunkedBlobHeader header,
    required int chunkIndex,
    required SecretKey key,
  }) async {
    if (encryptedChunkWithMac.length < macSize) {
      throw const FormatException('Chunk too short for MAC');
    }

    final cipherLen = encryptedChunkWithMac.length - macSize;
    final chunkCiphertext = encryptedChunkWithMac.sublist(0, cipherLen);
    final chunkMac = encryptedChunkWithMac.sublist(cipherLen);
    final chunkNonce = deriveChunkNonce(header.baseNonce, chunkIndex);

    final secretBox = SecretBox(
      chunkCiphertext,
      nonce: chunkNonce,
      mac: Mac(chunkMac),
    );

    final decrypted = await _algorithm.decrypt(secretBox, secretKey: key);
    return Uint8List.fromList(decrypted);
  }
}
