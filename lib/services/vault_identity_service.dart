import 'dart:convert';

import 'package:cryptography/cryptography.dart';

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
