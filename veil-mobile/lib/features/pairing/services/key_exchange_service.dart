// Veil Key Exchange Service

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:uuid/uuid.dart';
import '../models/friend_config.dart';
import '../models/qr_payload.dart';
import '../../../core/crypto/encryptor.dart';
import '../../../core/constants/frequencies.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/storage/secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;

class KeyExchangeService {
  static const _uuid = Uuid();

  KeyExchangeService();

  // ─── Offline Local Pairing (QR) ──────────────────────────────────────────────

  Future<FriendConfig> pairViaQr({
    required String myUserId,
    required String myUsername,
    required QrPayload scannedPayload,
  }) async {
    // Security: reject QR codes older than 5 minutes to prevent replay attacks
    // (e.g., a screenshot of a QR code used days later without the owner's knowledge).
    final qrAge = DateTime.now().millisecondsSinceEpoch - scannedPayload.timestamp;
    if (qrAge > const Duration(minutes: 5).inMilliseconds) {
      throw Exception('QR code has expired. Please ask your friend to show a new one.');
    }
    // Also reject QR codes with timestamps in the future (clock skew > 30 s).
    if (qrAge < -const Duration(seconds: 30).inMilliseconds) {
      throw Exception('QR code timestamp is in the future. Check your device clock.');
    }

    final privateB64 = await serviceLocator<VeilSecureStorage>().read(AppConstants.x25519PrivateKeyKey);
    final publicB64 = await serviceLocator<VeilSecureStorage>().read(AppConstants.x25519PublicKeyKey);
    if (privateB64 == null || publicB64 == null) {
      throw Exception('Static X25519 keys missing');
    }

    final ourKeyPair = SimpleKeyPairData(
      base64Decode(privateB64),
      publicKey: SimplePublicKey(base64Decode(publicB64), type: KeyPairType.x25519),
      type: KeyPairType.x25519,
    );

    final aesKey = await _computeAesKey(ourKeyPair, scannedPayload.ephemeralPublicKey);

    final combinedForSeed = (publicB64.compareTo(scannedPayload.ephemeralPublicKey) < 0)
        ? publicB64 + scannedPayload.ephemeralPublicKey
        : scannedPayload.ephemeralPublicKey + publicB64;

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

    // If we are online, broadcast our payload back to User A so they don't have to scan us.
    try {
      final supabase = serviceLocator<SupabaseClient>();
      final myProfile = await supabase.from('profiles').select('public_key').eq('id', myUserId).single();
      final mySigningKey = myProfile['public_key'] as String;
      final myPayload = QrPayload(
        userId: myUserId,
        username: myUsername,
        signingPublicKey: mySigningKey,
        ephemeralPublicKey: publicB64,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      final channel = supabase.channel('qr_pairing_${scannedPayload.userId}');
      channel.subscribe((status, [error]) async {
        // Always clean up the channel regardless of subscription outcome
        // to prevent WebSocket leaks when pairing fails or times out.
        if (status == RealtimeSubscribeStatus.subscribed) {
          try {
            await channel.sendBroadcastMessage(
              event: 'pairing_response',
              payload: {'qrData': myPayload.toBase64()},
            );
            // Small delay to ensure the message sends before unsubscribing.
            await Future.delayed(const Duration(milliseconds: 500));
          } finally {
            supabase.removeChannel(channel);
          }
        } else if (status == RealtimeSubscribeStatus.channelError ||
                   status == RealtimeSubscribeStatus.timedOut ||
                   status == RealtimeSubscribeStatus.closed) {
          // Subscription failed — still remove the channel to free the WebSocket.
          developer.log(
            'QR pairing channel subscription failed: $status',
            name: 'KeyExchangeService',
          );
          supabase.removeChannel(channel);
        }
      });
    } catch (e, st) {
      developer.log('Failed to broadcast online pairing response', error: e, stackTrace: st);
    }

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
    // extractBytes() returns an unmodifiable view — copy to a mutable list
    // before passing to SecretKey so HKDF can work with it safely.
    final sharedSecretBytes =
        Uint8List.fromList(await sharedSecretKey.extractBytes());

    // Use HKDF (same as KeyManager.deriveSharedKeyWithFriend) so keys are
    // always consistent regardless of which code path derived them.
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
    final derivedKey = await hkdf.deriveKey(
      secretKey: SecretKey(sharedSecretBytes),
      nonce: utf8.encode('veil_mesh_protocol_v1'),
    );
    return Uint8List.fromList(await derivedKey.extractBytes());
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
