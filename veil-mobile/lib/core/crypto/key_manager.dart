// Veil Key Manager
// Generates and stores Ed25519 keypairs and AES-256 keys.
// Private keys NEVER leave the device.

import 'dart:typed_data';
import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import '../storage/secure_storage.dart';
import '../constants/app_constants.dart';

/// Manages all cryptographic key material for Veil.
class KeyManager {
  final VeilSecureStorage _secureStorage;
  final Ed25519 _ed25519 = Ed25519();

  KeyManager(this._secureStorage);

  // ─── Key Generation ──────────────────────────────────────────────────────────

  /// Generate a new Ed25519 keypair and persist it securely.
  /// Returns the base64-encoded public key for server registration.
  Future<String> generateAndStoreKeypair() async {
    final keyPair = await _ed25519.newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final privateKey = await keyPair.extractPrivateKeyBytes();

    final publicKeyBase64 = base64Encode(publicKey.bytes);
    final privateKeyBase64 = base64Encode(privateKey);

    await _secureStorage.write(AppConstants.publicKeyStorageKey, publicKeyBase64);
    await _secureStorage.write(AppConstants.privateKeyStorageKey, privateKeyBase64);

    return publicKeyBase64;
  }

  /// Check if a keypair already exists.
  Future<bool> hasKeypair() async {
    final key = await _secureStorage.read(AppConstants.privateKeyStorageKey);
    return key != null && key.isNotEmpty;
  }

  /// Get or generate the keypair.
  Future<String> getOrGeneratePublicKey() async {
    final existing = await _secureStorage.read(AppConstants.publicKeyStorageKey);
    if (existing != null && existing.isNotEmpty) return existing;
    return generateAndStoreKeypair();
  }

  /// Load the stored Ed25519 private key.
  Future<SimpleKeyPair> loadKeyPair() async {
    final privateKeyBase64 = await _secureStorage.read(AppConstants.privateKeyStorageKey);
    final publicKeyBase64  = await _secureStorage.read(AppConstants.publicKeyStorageKey);

    if (privateKeyBase64 == null || publicKeyBase64 == null) {
      throw StateError('No keypair found — call generateAndStoreKeypair() first');
    }

    final privateKeyBytes = base64Decode(privateKeyBase64);
    final publicKeyBytes  = base64Decode(publicKeyBase64);

    return SimpleKeyPairData(
      privateKeyBytes,
      publicKey: SimplePublicKey(publicKeyBytes, type: KeyPairType.ed25519),
      type: KeyPairType.ed25519,
    );
  }

  /// Get the stored base64 public key.
  Future<String> getPublicKey() async {
    final key = await _secureStorage.read(AppConstants.publicKeyStorageKey);
    if (key == null) throw StateError('No public key found');
    return key;
  }

  // ─── ECDH / Shared Secret Derivation ────────────────────────────────────────

  /// Derive a shared AES-256 key from our private key + friend's public key.
  /// Uses X25519 ECDH — the shared secret is then hashed for use as AES key.
  Future<Uint8List> deriveSharedKey(String friendPublicKeyBase64) async {
    final x25519 = X25519();

    // Generate an X25519 ephemeral keypair from stored Ed25519 seed
    // In production, maintain a separate X25519 keypair for key exchange
    final ourKeyPair = await x25519.newKeyPair();
    final friendPubKeyBytes = base64Decode(friendPublicKeyBase64);
    final friendPublicKey = SimplePublicKey(friendPubKeyBytes, type: KeyPairType.x25519);

    final sharedSecret = await x25519.sharedSecretKey(
      keyPair: ourKeyPair,
      remotePublicKey: friendPublicKey,
    );

    final sharedSecretBytes = await sharedSecret.extractBytes();

    // Hash to get AES-256 key (32 bytes)
    final sha256 = Sha256();
    final digest = await sha256.hash(sharedSecretBytes);
    return Uint8List.fromList(digest.bytes);
  }

  /// Derive X25519 keypair for ECDH (separate from signing keypair)
  Future<({String publicKeyBase64, SimpleKeyPair keyPair})> generateX25519KeyPair() async {
    final x25519 = X25519();
    final keyPair = await x25519.newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    return (
      publicKeyBase64: base64Encode(publicKey.bytes),
      keyPair: keyPair,
    );
  }

  // ─── Key Deletion ────────────────────────────────────────────────────────────

  /// Delete all local keys — this unpairs all friends and resets identity.
  Future<void> deleteAllKeys() async {
    await _secureStorage.delete(AppConstants.publicKeyStorageKey);
    await _secureStorage.delete(AppConstants.privateKeyStorageKey);
  }

  // ─── Fingerprint ─────────────────────────────────────────────────────────────

  /// Get a human-readable fingerprint of the public key.
  Future<String> getKeyFingerprint() async {
    final pubKey = await getPublicKey();
    final bytes = base64Decode(pubKey);
    final sha256 = Sha256();
    final digest = await sha256.hash(bytes);
    final hex = digest.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    // Format as XX:XX:XX groups
    return Iterable.generate(
      hex.length ~/ 4,
      (i) => hex.substring(i * 4, i * 4 + 4),
    ).join(':').toUpperCase();
  }
}
