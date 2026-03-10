import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Wraps platform secure storage (iOS Keychain / Android Keystore).
///
/// Stores encrypted seed bytes keyed by wallet ID.
/// iOS uses kSecAttrAccessibleWhenUnlockedThisDeviceOnly.
/// Android uses EncryptedSharedPreferences (Keystore-backed).
class SecureStorageSource {
  SecureStorageSource({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  static const _seedPrefix = 'encrypted_seed_';

  /// Save encrypted seed bytes for a wallet.
  Future<void> saveEncryptedSeed(String walletId, List<int> data) async {
    final encoded = base64Encode(data);
    await _storage.write(key: '$_seedPrefix$walletId', value: encoded);
  }

  /// Read encrypted seed bytes for a wallet.
  Future<List<int>?> readEncryptedSeed(String walletId) async {
    final encoded = await _storage.read(key: '$_seedPrefix$walletId');
    if (encoded == null) return null;
    return base64Decode(encoded);
  }

  /// Delete encrypted seed for a wallet.
  Future<void> deleteEncryptedSeed(String walletId) async {
    await _storage.delete(key: '$_seedPrefix$walletId');
  }

  /// Check if any encrypted seed exists.
  Future<bool> hasEncryptedSeed() async {
    final all = await _storage.readAll();
    return all.keys.any((k) => k.startsWith(_seedPrefix));
  }

  /// Clear all secure storage data.
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
