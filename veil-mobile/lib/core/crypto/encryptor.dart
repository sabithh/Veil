// Veil Encryptor
// AES-256-GCM encryption/decryption for all radio messages.
// Uses the cryptography package — pure Dart, no native libs required.

import 'dart:typed_data';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'package:cryptography/cryptography.dart';

/// Handles all AES-256-GCM symmetric encryption for Veil messages.
class VeilEncryptor {
  static final AesGcm _aesGcm = AesGcm.with256bits();
  static final Random _random = Random.secure();

  // ─── Encrypt ─────────────────────────────────────────────────────────────────

  /// Encrypt plaintext with the given 32-byte AES key.
  /// Returns a base64-encoded ciphertext string (nonce + ciphertext + mac).
  static Future<String> encrypt(String plaintext, Uint8List keyBytes) async {
    if (keyBytes.length != 32) {
      throw ArgumentError('AES key must be exactly 32 bytes');
    }
    return Isolate.run(() async {
      final aesGcm = AesGcm.with256bits();
      final secretKey = SecretKey(keyBytes);
      final nonce     = aesGcm.newNonce();
      final plainBytes = Uint8List.fromList(utf8.encode(plaintext));

      final secretBox = await aesGcm.encrypt(
        plainBytes,
        secretKey: secretKey,
        nonce:     nonce,
      );

      final packed = Uint8List(
        secretBox.nonce.length + secretBox.cipherText.length + secretBox.mac.bytes.length,
      );
      int offset = 0;
      packed.setAll(offset, secretBox.nonce);         offset += secretBox.nonce.length;
      packed.setAll(offset, secretBox.cipherText);    offset += secretBox.cipherText.length;
      packed.setAll(offset, secretBox.mac.bytes);

      return base64Encode(packed);
    });
  }

  /// Encrypt raw bytes.
  static Future<String> encryptBytes(Uint8List plainBytes, Uint8List keyBytes) async {
    if (keyBytes.length != 32) {
      throw ArgumentError('AES key must be exactly 32 bytes');
    }

    final secretKey = SecretKey(keyBytes);
    final nonce     = _aesGcm.newNonce();

    final secretBox = await _aesGcm.encrypt(
      plainBytes,
      secretKey: secretKey,
      nonce:     nonce,
    );

    final packed = Uint8List(
      secretBox.nonce.length + secretBox.cipherText.length + secretBox.mac.bytes.length,
    );
    int offset = 0;
    packed.setAll(offset, secretBox.nonce);         offset += secretBox.nonce.length;
    packed.setAll(offset, secretBox.cipherText);    offset += secretBox.cipherText.length;
    packed.setAll(offset, secretBox.mac.bytes);

    return base64Encode(packed);
  }

  // ─── Decrypt ─────────────────────────────────────────────────────────────────

  /// Decrypt a base64-encoded ciphertext produced by [encrypt].
  static Future<String> decrypt(String encryptedBase64, Uint8List keyBytes) async {
    final decrypted = await decryptBytes(encryptedBase64, keyBytes);
    return utf8.decode(decrypted);
  }

  /// Decrypt and return raw bytes.
  static Future<Uint8List> decryptBytes(String encryptedBase64, Uint8List keyBytes) async {
    if (keyBytes.length != 32) {
      throw ArgumentError('AES key must be exactly 32 bytes');
    }

    final packed = base64Decode(encryptedBase64);
    const nonceLength = 12;
    const macLength   = 16;

    if (packed.length < nonceLength + macLength) {
      throw const FormatException('Ciphertext too short');
    }

    final nonce       = packed.sublist(0, nonceLength);
    final mac         = packed.sublist(packed.length - macLength);
    final cipherText  = packed.sublist(nonceLength, packed.length - macLength);

    final secretKey = SecretKey(keyBytes);
    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac:   Mac(mac),
    );

    try {
      final plainBytes = await _aesGcm.decrypt(secretBox, secretKey: secretKey);
      return Uint8List.fromList(plainBytes);
    } on SecretBoxAuthenticationError {
      throw const SecurityException('Message authentication failed — possible tampering');
    }
  }

  // ─── Key Utilities ───────────────────────────────────────────────────────────

  /// Generate a random 32-byte AES-256 key.
  static Uint8List generateKey() {
    final bytes = Uint8List(32);
    for (int i = 0; i < 32; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }

  /// Convert a base64 key string to bytes.
  static Uint8List keyFromBase64(String base64Key) => Uint8List.fromList(base64Decode(base64Key));

  /// Convert key bytes to base64.
  static String keyToBase64(Uint8List keyBytes) => base64Encode(keyBytes);
}

/// Thrown when message authentication fails (possible replay or tampering).
class SecurityException implements Exception {
  final String message;
  const SecurityException(this.message);
  @override
  String toString() => 'SecurityException: $message';
}
