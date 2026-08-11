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

    if (privateKeyBytes.length != 32) {
      throw StateError('Corrupted Ed25519 private key (${privateKeyBytes.length} bytes, expected 32)');
    }
    if (publicKeyBytes.length != 32) {
      throw StateError('Corrupted Ed25519 public key (${publicKeyBytes.length} bytes, expected 32)');
    }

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

  // ─── Static X25519 key (used for stable E2E key agreement) ────────────────

  /// Return our static X25519 public key (base64), generating it if needed.
  /// This key is uploaded to Supabase so friends can do ECDH with us.
  Future<String> getOrGenerateX25519PublicKey() async {
    final existing = await _secureStorage.read(AppConstants.x25519PublicKeyKey);
    if (existing != null && existing.isNotEmpty) return existing;
    await _generateAndStoreX25519KeyPair();
    return (await _secureStorage.read(AppConstants.x25519PublicKeyKey))!;
  }

  Future<void> _generateAndStoreX25519KeyPair() async {
    final x25519 = X25519();
    final keyPair = await x25519.newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final privateBytes = await keyPair.extractPrivateKeyBytes();
    await _secureStorage.write(
        AppConstants.x25519PublicKeyKey, base64Encode(publicKey.bytes));
    await _secureStorage.write(
        AppConstants.x25519PrivateKeyKey, base64Encode(privateBytes));
  }

  /// Derive a stable AES-256 shared key with a friend via static X25519 ECDH.
  /// Both parties independently derive the same key:
  ///   our_private × friend_public  ==  friend_private × our_public  (DH property)
  Future<Uint8List> deriveSharedKeyWithFriend(
      String friendX25519PublicKeyBase64) async {
    final x25519 = X25519();

    var privateB64 =
        await _secureStorage.read(AppConstants.x25519PrivateKeyKey);
    var publicB64 =
        await _secureStorage.read(AppConstants.x25519PublicKeyKey);
    if (privateB64 == null || publicB64 == null) {
      await _generateAndStoreX25519KeyPair();
      privateB64 =
          await _secureStorage.read(AppConstants.x25519PrivateKeyKey);
      publicB64 =
          await _secureStorage.read(AppConstants.x25519PublicKeyKey);
    }

    final ourKeyPair = SimpleKeyPairData(
      base64Decode(privateB64!),
      publicKey: SimplePublicKey(
          base64Decode(publicB64!), type: KeyPairType.x25519),
      type: KeyPairType.x25519,
    );

    final friendPubKey = SimplePublicKey(
        base64Decode(friendX25519PublicKeyBase64), type: KeyPairType.x25519);

    final sharedSecret = await x25519.sharedSecretKey(
      keyPair: ourKeyPair,
      remotePublicKey: friendPubKey,
    );

    // extractBytes() returns an unmodifiable view — copy to a mutable list.
    final sharedSecretBytes =
        Uint8List.fromList(await sharedSecret.extractBytes());
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
    final derivedKey = await hkdf.deriveKey(
      secretKey: SecretKey(sharedSecretBytes),
      nonce: utf8.encode('veil_mesh_protocol_v1'),
    );
    return Uint8List.fromList(await derivedKey.extractBytes());
  }

  // ─── Ephemeral X25519 keypair (used in QR pairing flow only) ───────────────

  /// Generate a one-shot X25519 keypair for QR pairing.
  /// The caller is responsible for discarding the keypair after use.
  Future<({String publicKeyBase64, SimpleKeyPair keyPair})>
      generateX25519KeyPair() async {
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
    await _secureStorage.delete(AppConstants.x25519PublicKeyKey);
    await _secureStorage.delete(AppConstants.x25519PrivateKeyKey);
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
