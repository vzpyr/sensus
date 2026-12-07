import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class VaultKeyBundle {
  final SecretKey masterKey;
  final String vaultId;
  final SecretKey idKey;
  final SecretKey recordKey;
  final SecretKey blobKey;
  final SecretKey localKey;

  static final Hmac _hmac = Hmac.sha256();

  const VaultKeyBundle._({
    required this.masterKey,
    required this.vaultId,
    required this.idKey,
    required this.recordKey,
    required this.blobKey,
    required this.localKey,
  });

  static Future<VaultKeyBundle> derive(SecretKey masterKey) async {
    final results = await Future.wait([
      _hmac.calculateMac(
        utf8.encode('sensus:vault-identity'),
        secretKey: masterKey,
      ),
      _hmac.calculateMac(utf8.encode('sensus:key:ids'), secretKey: masterKey),
      _hmac.calculateMac(
        utf8.encode('sensus:key:records'),
        secretKey: masterKey,
      ),
      _hmac.calculateMac(utf8.encode('sensus:key:blobs'), secretKey: masterKey),
      _hmac.calculateMac(utf8.encode('sensus:key:local'), secretKey: masterKey),
    ]);

    return VaultKeyBundle._(
      masterKey: masterKey,
      vaultId: _toHex(results[0].bytes),
      idKey: SecretKey(Uint8List.fromList(results[1].bytes)),
      recordKey: SecretKey(Uint8List.fromList(results[2].bytes)),
      blobKey: SecretKey(Uint8List.fromList(results[3].bytes)),
      localKey: SecretKey(Uint8List.fromList(results[4].bytes)),
    );
  }

  Future<String> deriveScopedId(String scope, String rawId) async {
    final mac = await _hmac.calculateMac(
      utf8.encode('$scope:$rawId'),
      secretKey: idKey,
    );
    return _toHex(mac.bytes);
  }

  Future<String> noteRecordId(String noteId) => deriveScopedId('note', noteId);

  Future<String> orderRecordId(String noteId) =>
      deriveScopedId('order', noteId);

  Future<String> blockRecordId(String blockId) =>
      deriveScopedId('block', blockId);

  Future<String> noteRefHash(String noteId) =>
      deriveScopedId('note-ref', noteId);

  Future<String> remoteBlobId(String blobId) => deriveScopedId('blob', blobId);

  List<int> syncRecordAad(String recordId) => utf8.encode('$vaultId:$recordId');

  List<int> localRecordAad(String table, String rowId) =>
      utf8.encode('local:$table:$rowId');

  static String _toHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

class VaultIdentityService {
  final Hmac _hmac = Hmac.sha256();

  Future<String> deriveVaultId(SecretKey vaultKey) async {
    final mac = await _hmac.calculateMac(
      utf8.encode('sensus:vault-identity'),
      secretKey: vaultKey,
    );
    return mac.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
