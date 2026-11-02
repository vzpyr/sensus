import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class EncryptionService {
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
  }) {
    return _algorithm.encrypt(utf8.encode(plaintext), secretKey: key);
  }

  Future<SecretBox> encryptBytes({
    required List<int> bytes,
    required SecretKey key,
  }) {
    return _algorithm.encrypt(bytes, secretKey: key);
  }

  Future<String> decrypt({
    required SecretBox secretBox,
    required SecretKey key,
  }) async {
    final clearTextBytes = await _algorithm.decrypt(secretBox, secretKey: key);
    return utf8.decode(clearTextBytes);
  }

  Future<Uint8List> decryptBytes({
    required SecretBox secretBox,
    required SecretKey key,
  }) async {
    final clearTextBytes = await _algorithm.decrypt(secretBox, secretKey: key);
    return Uint8List.fromList(clearTextBytes);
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
