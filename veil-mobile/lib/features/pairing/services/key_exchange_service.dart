// Veil Key Exchange Service

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:uuid/uuid.dart';
import '../models/friend_config.dart';
import '../models/qr_payload.dart';
import '../../../core/crypto/key_manager.dart';
import '../../../core/crypto/encryptor.dart';
import '../../../core/constants/frequencies.dart';
import '../../../core/constants/app_constants.dart';

class KeyExchangeService {
  final KeyManager _keyManager;
  static const _uuid = Uuid();

  KeyExchangeService({
    required KeyManager keyManager,
  }) : _keyManager = keyManager;

  // ─── Offline Local Pairing (QR) ──────────────────────────────────────────────

  Future<FriendConfig> pairViaQr({
    required String myUserId,
    required String myUsername,
    required QrPayload scannedPayload,
  }) async {
    final ourX25519 = await _keyManager.generateX25519KeyPair();
    final aesKey = await _computeAesKey(ourX25519.keyPair, scannedPayload.ephemeralPublicKey);

    final combinedForSeed = (ourX25519.publicKeyBase64.compareTo(scannedPayload.ephemeralPublicKey) < 0)
        ? ourX25519.publicKeyBase64 + scannedPayload.ephemeralPublicKey
        : scannedPayload.ephemeralPublicKey + ourX25519.publicKeyBase64;

    // Derive a stable integer seed from raw byte values instead of .hashCode,
    // which is not guaranteed to be consistent across Dart versions or platforms.
    final seedBytes = utf8.encode(combinedForSeed);
    final seed = seedBytes.take(8).fold<int>(
        0, (acc, b) => ((acc << 8) | b) & 0x7FFFFFFFFFFFFFFF);
    final rand = Random(seed);

    final allFreqs = List<double>.from(VeilFrequencies.defaultFrequencies)..shuffle(rand);
    final primary = allFreqs.first;
    final backups = allFreqs.skip(1).take(7).toList();

    final beaconPattern = _generateBeaconPattern(myUserId, scannedPayload.userId);
    final sharedKeyBase64 = VeilEncryptor.keyToBase64(aesKey);

    return FriendConfig(
      id:                    _uuid.v4(),
      friendId:              scannedPayload.userId,
      friendUsername:        scannedPayload.username,
      friendPublicKey:       scannedPayload.signingPublicKey,
      sharedEncryptionKey:   sharedKeyBase64,
      primaryFrequency:      primary,
      backupFrequencies:     backups,
      beaconPattern:         beaconPattern,
      beaconIntervalSeconds: AppConstants.defaultBeaconIntervalSeconds,
      protocolVersion:       1,
      pairedAt:              DateTime.now(),
    );
  }

  // ─── Private Helpers ──────────────────────────────────────────────────────────

  Future<Uint8List> _computeAesKey(SimpleKeyPair ourKeyPair, String friendPublicKeyBase64) async {
    final x25519 = X25519();
    final friendPubBytes = base64Decode(friendPublicKeyBase64);
    final friendPubKey = SimplePublicKey(friendPubBytes, type: KeyPairType.x25519);

    final sharedSecretKey = await x25519.sharedSecretKey(
      keyPair: ourKeyPair,
      remotePublicKey: friendPubKey,
    );
    final sharedSecretBytes = await sharedSecretKey.extractBytes();

    final digest = await Sha256().hash(sharedSecretBytes);
    return Uint8List.fromList(digest.bytes);
  }

  String _generateBeaconPattern(String userAId, String userBId) {
    final combined = [userAId, userBId]..sort();
    final bytes = utf8.encode(combined.join('|'));
    return base64Encode(bytes).substring(0, 16);
  }

  /// Compute a 6-digit short authentication string from a shared AES key.
  /// Both peers derive the same digits independently — matching codes means no MitM.
  /// Format: "123 456". 1-in-1M collision odds.
  static Future<String> computeSas(Uint8List sharedKey) async {
    final digest = await Sha256().hash(sharedKey);
    final b = digest.bytes;
    final v = (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3];
    final code = (v & 0x7FFFFFFF) % 1000000;
    final s = code.toString().padLeft(6, '0');
    return '${s.substring(0, 3)} ${s.substring(3, 6)}';
  }
}
