import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class BiometricAuthService {
  static const String _vaultKeyStorageKey = 'sensus_vault_key';

  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;

  BiometricAuthService({
    LocalAuthentication? auth,
    FlutterSecureStorage? storage,
  }) : _auth = auth ?? LocalAuthentication(),
       _storage = storage ?? const FlutterSecureStorage();

  Future<bool> isDeviceSupported() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return isSupported && canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (_) {
      return const [];
    }
  }

  Future<bool> canAuthenticate() async {
    try {
      final supported = await isDeviceSupported();
      if (!supported) return false;
      final biometrics = await getAvailableBiometrics();
      return biometrics.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({required String localizedReason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> isBiometricUnlockEnabled() async {
    try {
      final stored = await _storage.read(
        key: _vaultKeyStorageKey,
        aOptions: const AndroidOptions(resetOnError: true),
        iOptions: const IOSOptions(
          accessibility: KeychainAccessibility.first_unlock,
        ),
      );
      return stored != null && stored.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> storeVaultKeyBytes(List<int> bytes) async {
    final encoded = base64Encode(bytes);
    await _storage.write(
      key: _vaultKeyStorageKey,
      value: encoded,
      aOptions: const AndroidOptions(resetOnError: true),
      iOptions: const IOSOptions(
        accessibility: KeychainAccessibility.first_unlock,
      ),
    );
  }

  Future<SecretKey?> getStoredVaultSecretKey() async {
    try {
      final stored = await _storage.read(
        key: _vaultKeyStorageKey,
        aOptions: const AndroidOptions(resetOnError: true),
        iOptions: const IOSOptions(
          accessibility: KeychainAccessibility.first_unlock,
        ),
      );
      if (stored == null || stored.isEmpty) return null;
      final bytes = base64Decode(stored);
      return SecretKey(bytes);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearStoredVaultKey() async {
    try {
      await _storage.delete(
        key: _vaultKeyStorageKey,
        aOptions: const AndroidOptions(resetOnError: true),
        iOptions: const IOSOptions(
          accessibility: KeychainAccessibility.first_unlock,
        ),
      );
    } catch (_) {}
  }
}
