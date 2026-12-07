import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

class ChunkedBlobHeader {
  static const List<int> magicBytes = [0x53, 0x4E, 0x53, 0x42];
  static const int version = 2;
  static const int nonceSize = 12;
  static const int macSize = 16;
  static const int innerHeaderSize = 32;
  static const int headerSize = nonceSize + innerHeaderSize + macSize;
  static final List<int> _headerAad = utf8.encode('sensus:blob-header');
  static final AesGcm _algorithm = AesGcm.with256bits();

  final int chunkSize;
  final int plaintextLength;
  final Uint8List baseNonce;
  final Uint8List headerNonce;
  final Uint8List headerMac;

  const ChunkedBlobHeader({
    required this.chunkSize,
    required this.plaintextLength,
    required this.baseNonce,
    required this.headerNonce,
    required this.headerMac,
  });

  Uint8List chunkAad(int chunkIndex) {
    final aad = Uint8List(nonceSize + macSize + 4);
    aad.setRange(0, nonceSize, headerNonce);
    aad.setRange(nonceSize, nonceSize + macSize, headerMac);
    ByteData.sublistView(aad)
        .setUint32(nonceSize + macSize, chunkIndex, Endian.big);
    return aad;
  }

  static Future<({ChunkedBlobHeader header, Uint8List encodedBytes})>
  createEncrypted({
    required int chunkSize,
    required int plaintextLength,
    required Uint8List baseNonce,
    required Uint8List headerNonce,
    required SecretKey key,
  }) async {
    final inner = Uint8List(innerHeaderSize);
    final data = ByteData.sublistView(inner);
    inner.setRange(0, 4, magicBytes);
    inner[4] = version;
    inner[5] = 0;
    inner[6] = 0;
    inner[7] = 0;
    data.setUint32(8, chunkSize, Endian.big);
    final high = (plaintextLength >> 32) & 0xFFFFFFFF;
    final low = plaintextLength & 0xFFFFFFFF;
    data.setUint32(12, high, Endian.big);
    data.setUint32(16, low, Endian.big);
    inner.setRange(20, 32, baseNonce);

    final box = await _algorithm.encrypt(
      inner,
      secretKey: key,
      nonce: headerNonce,
      aad: _headerAad,
    );

    final headerMac = Uint8List.fromList(box.mac.bytes);
    final encoded = Uint8List(headerSize);
    encoded.setRange(0, nonceSize, headerNonce);
    encoded.setRange(nonceSize, nonceSize + innerHeaderSize, box.cipherText);
    encoded.setRange(nonceSize + innerHeaderSize, headerSize, headerMac);

    return (
      header: ChunkedBlobHeader(
        chunkSize: chunkSize,
        plaintextLength: plaintextLength,
        baseNonce: baseNonce,
        headerNonce: headerNonce,
        headerMac: headerMac,
      ),
      encodedBytes: encoded,
    );
  }

  static Future<ChunkedBlobHeader> fromEncryptedBytes(
    Uint8List bytes, {
    required SecretKey key,
  }) async {
    if (bytes.length < headerSize) {
      throw const FormatException('Invalid header size');
    }

    final headerNonce = Uint8List.fromList(bytes.sublist(0, nonceSize));
    final cipherText = bytes.sublist(nonceSize, nonceSize + innerHeaderSize);
    final headerMac = Uint8List.fromList(
      bytes.sublist(nonceSize + innerHeaderSize, headerSize),
    );

    final inner = Uint8List.fromList(
      await _algorithm.decrypt(
        SecretBox(cipherText, nonce: headerNonce, mac: Mac(headerMac)),
        secretKey: key,
        aad: _headerAad,
      ),
    );

    if (inner.length != innerHeaderSize) {
      throw const FormatException('Invalid inner header size');
    }

    if (inner[0] != magicBytes[0] ||
        inner[1] != magicBytes[1] ||
        inner[2] != magicBytes[2] ||
        inner[3] != magicBytes[3]) {
      throw const FormatException('Invalid magic bytes');
    }

    final ver = inner[4];
    if (ver != version) {
      throw FormatException('Unsupported version: $ver');
    }

    final data = ByteData.sublistView(inner);
    final chunkSize = data.getUint32(8, Endian.big);
    if (chunkSize == 0) {
      throw const FormatException('Invalid chunk size');
    }
    final high = data.getUint32(12, Endian.big);
    final low = data.getUint32(16, Endian.big);
    final plaintextLength = (high << 32) | low;
    if (plaintextLength < 0) {
      throw const FormatException('Invalid plaintext length');
    }
    final baseNonce = Uint8List.fromList(inner.sublist(20, 32));

    return ChunkedBlobHeader(
      chunkSize: chunkSize,
      plaintextLength: plaintextLength,
      baseNonce: baseNonce,
      headerNonce: headerNonce,
      headerMac: headerMac,
    );
  }
}

class ChunkedBlobCipher {
  static const int defaultChunkSize = 256 * 1024;
  static const int macSize = 16;
  static const int nonceSize = 12;

  final AesGcm _algorithm = AesGcm.with256bits();
  final Random _secureRandom = Random.secure();

  Uint8List generateRandomNonce() {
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
    final headerNonce = generateRandomNonce();
    final baseNonce = generateRandomNonce();
    final created = await ChunkedBlobHeader.createEncrypted(
      chunkSize: chunkSize,
      plaintextLength: plaintext.length,
      baseNonce: baseNonce,
      headerNonce: headerNonce,
      key: key,
    );
    final header = created.header;

    final numChunks = plaintext.isEmpty
        ? 0
        : ((plaintext.length + chunkSize - 1) ~/ chunkSize);

    final totalCiphertextSize =
        ChunkedBlobHeader.headerSize + plaintext.length + (numChunks * macSize);

    final result = Uint8List(totalCiphertextSize);
    result.setRange(0, ChunkedBlobHeader.headerSize, created.encodedBytes);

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
        aad: header.chunkAad(i),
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

    final header = await ChunkedBlobHeader.fromEncryptedBytes(
      ciphertext.sublist(0, ChunkedBlobHeader.headerSize),
      key: key,
    );

    final chunkSize = header.chunkSize;
    final numChunks = header.plaintextLength == 0
        ? 0
        : (header.plaintextLength + chunkSize - 1) ~/ chunkSize;
    final expectedTotalSize =
        ChunkedBlobHeader.headerSize +
        header.plaintextLength +
        (numChunks * macSize);
    if (ciphertext.length != expectedTotalSize) {
      throw const FormatException('Invalid encrypted blob length');
    }

    final plaintext = Uint8List(header.plaintextLength);
    if (header.plaintextLength == 0) {
      return plaintext;
    }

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

      final decrypted = await _algorithm.decrypt(
        secretBox,
        secretKey: key,
        aad: header.chunkAad(i),
      );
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

    final decrypted = await _algorithm.decrypt(
      secretBox,
      secretKey: key,
      aad: header.chunkAad(chunkIndex),
    );
    return Uint8List.fromList(decrypted);
  }
}
