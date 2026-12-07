import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class EncryptionService {
  static const int nonceLength = 12;
  static const int macLength = 16;
  static const int defaultPadBucket = 256;

  final AesGcm _algorithm = AesGcm.with256bits();
  final Pbkdf2 _kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 100000,
    bits: 256,
  );

  static const String canaryToken = 'sensus_vault_verified';

  Future<Uint8List> generateSalt(String passphrase) async {
    final digest = await Sha256().hash(
      utf8.encode('sensus:vault-salt:$passphrase'),
    );
    return Uint8List.fromList(digest.bytes);
  }

  Future<SecretKey> deriveKey({
    required String passphrase,
    required List<int> salt,
  }) {
    return _kdf.deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: salt,
    );
  }

  Future<SecretBox> encrypt({
    required String plaintext,
    required SecretKey key,
    List<int> aad = const <int>[],
  }) {
    return _algorithm.encrypt(utf8.encode(plaintext), secretKey: key, aad: aad);
  }

  Future<SecretBox> encryptBytes({
    required List<int> bytes,
    required SecretKey key,
    List<int> aad = const <int>[],
  }) {
    return _algorithm.encrypt(bytes, secretKey: key, aad: aad);
  }

  Future<String> decrypt({
    required SecretBox secretBox,
    required SecretKey key,
    List<int> aad = const <int>[],
  }) async {
    final clearTextBytes = await _algorithm.decrypt(
      secretBox,
      secretKey: key,
      aad: aad,
    );
    return utf8.decode(clearTextBytes);
  }

  Future<Uint8List> decryptBytes({
    required SecretBox secretBox,
    required SecretKey key,
    List<int> aad = const <int>[],
  }) async {
    final clearTextBytes = await _algorithm.decrypt(
      secretBox,
      secretKey: key,
      aad: aad,
    );
    return Uint8List.fromList(clearTextBytes);
  }

  Future<Uint8List> sealRecord({
    required Map<String, dynamic> data,
    required SecretKey key,
    required List<int> aad,
    int padBucket = defaultPadBucket,
  }) async {
    final jsonBytes = utf8.encode(jsonEncode(data));
    final unpaddedLen = 4 + jsonBytes.length;
    final paddedLen = ((unpaddedLen + padBucket - 1) ~/ padBucket) * padBucket;
    final plaintext = Uint8List(paddedLen);
    ByteData.sublistView(plaintext).setUint32(0, jsonBytes.length, Endian.big);
    plaintext.setRange(4, unpaddedLen, jsonBytes);

    final box = await _algorithm.encrypt(plaintext, secretKey: key, aad: aad);
    final result = Uint8List(nonceLength + box.cipherText.length + macLength);
    result.setRange(0, nonceLength, box.nonce);
    result.setRange(
      nonceLength,
      nonceLength + box.cipherText.length,
      box.cipherText,
    );
    result.setRange(
      nonceLength + box.cipherText.length,
      result.length,
      box.mac.bytes,
    );
    return result;
  }

  Future<Map<String, dynamic>> openRecord({
    required Uint8List payload,
    required SecretKey key,
    required List<int> aad,
  }) async {
    if (payload.length < nonceLength + 4 + macLength) {
      throw const FormatException('Encrypted record payload is too short');
    }
    final nonce = payload.sublist(0, nonceLength);
    final cipherEnd = payload.length - macLength;
    final cipherText = payload.sublist(nonceLength, cipherEnd);
    final mac = payload.sublist(cipherEnd);

    final plaintext = Uint8List.fromList(
      await _algorithm.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
        aad: aad,
      ),
    );
    if (plaintext.length < 4) {
      throw const FormatException('Decrypted record frame is too short');
    }
    final jsonLen = ByteData.sublistView(plaintext).getUint32(0, Endian.big);
    if (4 + jsonLen > plaintext.length) {
      throw const FormatException('Invalid record frame length');
    }
    final jsonStr = utf8.decode(plaintext.sublist(4, 4 + jsonLen));
    return jsonDecode(jsonStr) as Map<String, dynamic>;
  }

  static Uint8List extractRecordNonce(Uint8List payload) {
    if (payload.length < nonceLength) {
      return Uint8List(0);
    }
    return Uint8List.fromList(payload.sublist(0, nonceLength));
  }

  Future<SecretBox> createCanary(SecretKey key) {
    return encrypt(plaintext: canaryToken, key: key);
  }

  Future<bool> verifyCanary({
    required SecretKey key,
    required Uint8List nonce,
    required Uint8List ciphertext,
    required Uint8List mac,
  }) async {
    try {
      final box = SecretBox(ciphertext, nonce: nonce, mac: Mac(mac));
      final decrypted = await decrypt(secretBox: box, key: key);
      return decrypted == canaryToken;
    } catch (_) {
      return false;
    }
  }
}
