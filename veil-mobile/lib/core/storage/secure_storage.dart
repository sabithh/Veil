// Veil Secure Storage
// Wraps flutter_secure_storage for biometric/keychain-backed key storage.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Provides encrypted key-value storage backed by platform keychain.
/// On Android: uses the Android Keystore System.
/// On iOS: uses the iOS Keychain Services.
class VeilSecureStorage {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      storageCipherAlgorithm: StorageCipherAlgorithm.AES_GCM_NoPadding,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
      synchronizable: false, // Never sync to iCloud
    ),
  );

  /// Write a value to secure storage.
  Future<void> write(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  /// Read a value from secure storage.
  Future<String?> read(String key) async {
    return _storage.read(key: key);
  }

  /// Delete a specific key.
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
  }

  /// Delete all stored values.
  Future<void> deleteAll() async {
    await _storage.deleteAll();
  }

  /// Check if a key exists.
  Future<bool> containsKey(String key) async {
    return _storage.containsKey(key: key);
  }
}
