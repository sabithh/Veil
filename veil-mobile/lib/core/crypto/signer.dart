// Veil Ed25519 Signer
// Signs radio packets for authentication.
// Prevents packet forgery and replay attacks.

import 'dart:typed_data';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:cryptography/cryptography.dart';

/// Signs and verifies Veil radio packets using Ed25519.
class VeilSigner {
  static final Ed25519 _ed25519 = Ed25519();

  // ─── Sign ─────────────────────────────────────────────────────────────────────

  /// Sign a message (bytes) with the given Ed25519 private key pair.
  /// Returns a base64-encoded signature string.
  static Future<String> sign(Uint8List message, SimpleKeyPair keyPair) async {
    final signature = await _ed25519.sign(message, keyPair: keyPair);
    return base64Encode(signature.bytes);
  }

  /// Sign a string message.
  static Future<String> signString(String message, SimpleKeyPair keyPair) async {
    return sign(Uint8List.fromList(utf8.encode(message)), keyPair);
  }

  // ─── Verify ───────────────────────────────────────────────────────────────────

  /// Verify a signature against a message and public key.
  /// Returns true if valid, false if invalid.
  static Future<bool> verify({
    required Uint8List message,
    required String signatureBase64,
    required String publicKeyBase64,
  }) async {
    try {
      final signatureBytes = base64Decode(signatureBase64);
      final pubKeyBytes    = base64Decode(publicKeyBase64);

      final publicKey = SimplePublicKey(pubKeyBytes, type: KeyPairType.ed25519);
      final signature = Signature(signatureBytes, publicKey: publicKey);

      return await _ed25519.verify(message, signature: signature);
    } catch (e, st) {
      developer.log('Signature verification failed', name: 'VeilSigner', error: e, stackTrace: st);
      return false;
    }
  }

  /// Verify a signature against a string message.
  static Future<bool> verifyString({
    required String message,
    required String signatureBase64,
    required String publicKeyBase64,
  }) async {
    return verify(
      message:         Uint8List.fromList(utf8.encode(message)),
      signatureBase64: signatureBase64,
      publicKeyBase64: publicKeyBase64,
    );
  }

  // ─── Canonical Signing Target ─────────────────────────────────────────────────

  /// Create the canonical byte representation of a packet for signing.
  /// Format: packetId|fromId|toId|timestamp|encryptedPayload
  /// This ensures signatures are tied to all critical fields.
  static Uint8List packetSigningBytes({
    required String packetId,
    required String fromId,
    required String toId,
    required int timestamp,
    required String encryptedPayload,
  }) {
    final canonical = '$packetId|$fromId|$toId|$timestamp|$encryptedPayload';
    return Uint8List.fromList(utf8.encode(canonical));
  }
}
